import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'movie.dart';

class ApiService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://api.themoviedb.org/3',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  String? get _apiKey => dotenv.env['TMDB_API_KEY'];

  // --- 1. EXISTING: Trending & Basic Search ---
  Future<List<Movie>> getTrendingMovies() async {
    return _fetch('/trending/movie/day');
  }

  Future<List<Movie>> getRecommendations(int movieId) async {
    return _fetch('/movie/$movieId/recommendations');
  }

  // --- 2. NEW: Advanced Search Logic ---
  Future<List<Movie>> searchBy(String query, String type) async {
    if (type == 'Movie Name') {
      return _fetch('/search/movie', params: {'query': query});
    } 
    
    else if (type == 'Actor') {
      // Step A: Find the Person ID
      final personId = await _searchPersonId(query);
      if (personId == null) return [];
      // Step B: Get movies where they act
      return _fetch('/discover/movie', params: {'with_cast': personId, 'sort_by': 'popularity.desc'});
    } 
    
    else if (type == 'Director') {
      // Step A: Find the Person ID
      final personId = await _searchPersonId(query);
      if (personId == null) return [];
      // Step B: Get movies where they direct (crew)
      return _fetch('/discover/movie', params: {'with_crew': personId, 'sort_by': 'popularity.desc'});
    } 
    
    else if (type == 'Genre') {
      // Step A: Find Genre ID locally (API doesn't search genres by name well)
      final genreId = _getGenreId(query);
      if (genreId == null) return [];
      // Step B: Get movies by Genre
      return _fetch('/discover/movie', params: {'with_genres': genreId, 'sort_by': 'popularity.desc'});
    }

    return [];
  }

  // Helper: Find Person ID by Name
  Future<int?> _searchPersonId(String name) async {
    try {
      if (_apiKey == null) return null;
      final response = await _dio.get('/search/person', queryParameters: {'api_key': _apiKey, 'query': name});
      if (response.statusCode == 200) {
        final results = response.data['results'] as List;
        if (results.isNotEmpty) return results[0]['id'];
      }
    } catch (e) {
      print("Person Search Error: $e");
    }
    return null;
  }

  // Helper: Fetch Logic
  Future<List<Movie>> _fetch(String endpoint, {Map<String, dynamic>? params}) async {
    try {
      if (_apiKey == null) return [];
      final queryParams = <String, dynamic>{'api_key': _apiKey, 'language': 'en-US'};
      if (params != null) queryParams.addAll(params);

      final response = await _dio.get(endpoint, queryParameters: queryParams);
      if (response.statusCode == 200) {
        final results = response.data['results'] as List;
        return results.map((json) => Movie.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print("API Error: $e");
      return [];
    }
  }

  // Helper: Static Genre Map (TMDB Genre IDs)
  int? _getGenreId(String genreName) {
    final map = {
      'action': 28, 'adventure': 12, 'animation': 16, 'comedy': 35,
      'crime': 80, 'documentary': 99, 'drama': 18, 'family': 10751,
      'fantasy': 14, 'history': 36, 'horror': 27, 'music': 10402,
      'mystery': 9648, 'romance': 10749, 'scifi': 878, 'science fiction': 878,
      'thriller': 53, 'war': 10752, 'western': 37
    };
    return map[genreName.toLowerCase()];
  }
}