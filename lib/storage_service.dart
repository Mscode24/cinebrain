import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'movie.dart';

class StorageService {
  static const String _watchlistKey = 'watchlist_movies';
  static const String _watchedKey = 'watched_movies';

  // --- GENERIC HELPERS ---
  
  Future<void> _saveToList(String key, Movie movie) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> list = prefs.getStringList(key) ?? [];
    
    // Check duplication by ID
    bool exists = list.any((s) => Movie.fromJson(jsonDecode(s)).id == movie.id);
    
    if (!exists) {
      list.add(jsonEncode(movie.toJson()));
      await prefs.setStringList(key, list);
    }
  }

  Future<List<Movie>> _getList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> list = prefs.getStringList(key) ?? [];
    return list.map((str) => Movie.fromJson(jsonDecode(str))).toList();
  }

  Future<void> _removeFromList(String key, int movieId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> list = prefs.getStringList(key) ?? [];
    list.removeWhere((s) => Movie.fromJson(jsonDecode(s)).id == movieId);
    await prefs.setStringList(key, list);
  }

  Future<bool> _isMovieInList(String key, int movieId) async {
    final list = await _getList(key);
    return list.any((m) => m.id == movieId);
  }

  // --- PUBLIC METHODS ---

  // WATCHLIST (Plan to Watch)
  Future<void> addToWatchlist(Movie movie) => _saveToList(_watchlistKey, movie);
  Future<List<Movie>> getWatchlist() => _getList(_watchlistKey);
  Future<void> removeFromWatchlist(int id) => _removeFromList(_watchlistKey, id);
  Future<bool> isInWatchlist(int id) => _isMovieInList(_watchlistKey, id);

  // WATCHED (Already Seen)
  Future<void> addToWatched(Movie movie) => _saveToList(_watchedKey, movie);
  Future<List<Movie>> getWatched() => _getList(_watchedKey);
  Future<void> removeFromWatched(int id) => _removeFromList(_watchedKey, id);
  Future<bool> isWatched(int id) => _isMovieInList(_watchedKey, id);
  
  // Move from Watchlist -> Watched
  Future<void> markAsWatched(Movie movie) async {
    await removeFromWatchlist(movie.id);
    await addToWatched(movie);
  }
}