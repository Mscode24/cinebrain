import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'api_service.dart';
import 'movie.dart';
import 'storage_service.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(const MaterialApp(home: HomeScreen()));
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final List<Widget> _pages = [const MovieSearchScreen(), const LibraryPage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.black,
        selectedItemColor: Colors.cyanAccent,
        unselectedItemColor: Colors.grey,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.search), label: "Discover"),
          BottomNavigationBarItem(icon: Icon(Icons.video_library), label: "Library"),
        ],
      ),
    );
  }
}

// --- SEARCH SCREEN (UPDATED) ---
class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key});
  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final ApiService _apiService = ApiService();
  List<Movie> _movies = [];
  bool _isLoading = false;
  Timer? _debounce;
  final TextEditingController _controller = TextEditingController();

  // Search Filter State
  String _selectedFilter = 'Movie Name';
  final List<String> _filters = ['Movie Name', 'Actor', 'Director', 'Genre'];

  @override
  void initState() {
    super.initState();
    _loadTrending();
  }

  Future<void> _loadTrending() async {
    setState(() => _isLoading = true);
    final movies = await _apiService.getTrendingMovies();
    if(mounted) setState(() { _movies = movies; _isLoading = false; });
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) { _loadTrending(); return; }
    setState(() => _isLoading = true);
    
    // Call the new SearchBy method
    final movies = await _apiService.searchBy(query, _selectedFilter);
    
    if(mounted) setState(() { _movies = movies; _isLoading = false; });
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () => _performSearch(query));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        backgroundColor: Colors.black,
        toolbarHeight: 120, // Taller AppBar for Filters
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SEARCH BAR
            TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search by $_selectedFilter...",
                hintStyle: const TextStyle(color: Colors.white54),
                border: InputBorder.none,
                icon: const Icon(Icons.search, color: Colors.cyanAccent),
                suffixIcon: _controller.text.isNotEmpty 
                  ? IconButton(icon: const Icon(Icons.clear, color: Colors.grey), onPressed: () {
                      _controller.clear();
                      _loadTrending();
                    }) 
                  : null,
              ),
              onChanged: _onSearchChanged,
            ),
            const SizedBox(height: 10),
            
            // FILTER CHIPS
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      selectedColor: Colors.cyanAccent,
                      backgroundColor: Colors.grey[800],
                      labelStyle: TextStyle(color: isSelected ? Colors.black : Colors.white),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() { 
                            _selectedFilter = filter;
                            // Re-search if text exists
                            if (_controller.text.isNotEmpty) _performSearch(_controller.text);
                          });
                        }
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
          : _movies.isEmpty 
             ? const Center(child: Text("No results found.", style: TextStyle(color: Colors.white54)))
             : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: _movies.length,
                  itemBuilder: (context, index) => MovieCard(movie: _movies[index]),
                ),
    );
  }
}

// --- LIBRARY & DETAIL SCREENS (Unchanged, but included for complete file) ---
// (Copying previous code structure for Card, Library, and Detail to keep file complete)

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A12),
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: const Text("My Library"),
          bottom: const TabBar(
            indicatorColor: Colors.cyanAccent,
            labelColor: Colors.cyanAccent,
            unselectedLabelColor: Colors.grey,
            tabs: [Tab(text: "WATCHLIST", icon: Icon(Icons.bookmark_border)), Tab(text: "WATCHED", icon: Icon(Icons.check_circle_outline))],
          ),
        ),
        body: const TabBarView(children: [MovieListTab(isWatched: false), MovieListTab(isWatched: true)]),
      ),
    );
  }
}

class MovieListTab extends StatefulWidget {
  final bool isWatched;
  const MovieListTab({super.key, required this.isWatched});
  @override
  State<MovieListTab> createState() => _MovieListTabState();
}

class _MovieListTabState extends State<MovieListTab> {
  final StorageService _storage = StorageService();
  List<Movie> _movies = [];
  bool _isLoading = true;

  @override
  void initState() { super.initState(); _loadData(); }

  Future<void> _loadData() async {
    final movies = widget.isWatched ? await _storage.getWatched() : await _storage.getWatchlist();
    if(mounted) setState(() { _movies = movies; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_movies.isEmpty) return const Center(child: Text("List is empty", style: TextStyle(color: Colors.white54)));

    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: _movies.length,
      itemBuilder: (context, index) {
        final movie = _movies[index];
        return Dismissible(
          key: Key("${movie.id}_${widget.isWatched}"),
          background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
          onDismissed: (_) async {
            if (widget.isWatched) await _storage.removeFromWatched(movie.id);
            else await _storage.removeFromWatchlist(movie.id);
            _loadData();
          },
          child: MovieCard(movie: movie, onReturn: _loadData),
        );
      },
    );
  }
}

class MovieCard extends StatelessWidget {
  final Movie movie;
  final VoidCallback? onReturn;
  const MovieCard({super.key, required this.movie, this.onReturn});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (context) => MovieDetailScreen(movie: movie)));
        if (onReturn != null) onReturn!();
      },
      child: Card(
        color: const Color(0xFF1E1E2C),
        margin: const EdgeInsets.only(bottom: 15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (movie.posterPath.isNotEmpty)
              ClipRRect(borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), bottomLeft: Radius.circular(4)), child: Image.network(movie.fullPosterUrl, width: 100, height: 150, fit: BoxFit.cover)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(movie.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 5),
                    Row(children: [const Icon(Icons.star, color: Colors.amber, size: 16), const SizedBox(width: 5), Text("${movie.rating.toStringAsFixed(1)}/10", style: const TextStyle(color: Colors.white70))]),
                    const SizedBox(height: 8),
                    Text(movie.overview, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MovieDetailScreen extends StatefulWidget {
  final Movie movie;
  const MovieDetailScreen({super.key, required this.movie});
  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  final StorageService _storage = StorageService();
  bool _inWatchlist = false;
  bool _isWatched = false;
  List<Movie> _recommendations = [];
  bool _isLoadingRecs = true;

  @override
  void initState() { super.initState(); _checkStatus(); _fetchRecs(); }

  Future<void> _checkStatus() async {
    final inWl = await _storage.isInWatchlist(widget.movie.id);
    final isW = await _storage.isWatched(widget.movie.id);
    if(mounted) setState(() { _inWatchlist = inWl; _isWatched = isW; });
  }

  Future<void> _fetchRecs() async {
    final recs = await ApiService().getRecommendations(widget.movie.id);
    if(mounted) setState(() { _recommendations = recs; _isLoadingRecs = false; });
  }

  Future<void> _toggleWatchlist() async {
    if (_inWatchlist) await _storage.removeFromWatchlist(widget.movie.id);
    else await _storage.addToWatchlist(widget.movie);
    _checkStatus();
  }

  Future<void> _toggleWatched() async {
    if (_isWatched) await _storage.removeFromWatched(widget.movie.id);
    else await _storage.markAsWatched(widget.movie);
    _checkStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400, pinned: true, backgroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(widget.movie.title, style: const TextStyle(color: Colors.white, shadows: [Shadow(color: Colors.black, blurRadius: 10)])),
              background: widget.movie.posterPath.isNotEmpty ? Image.network(widget.movie.fullPosterUrl, fit: BoxFit.cover) : Container(color: Colors.grey),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  ElevatedButton.icon(onPressed: _toggleWatchlist, icon: Icon(_inWatchlist ? Icons.check : Icons.add), label: Text(_inWatchlist ? "In Watchlist" : "Watchlist"), style: ElevatedButton.styleFrom(backgroundColor: _inWatchlist ? Colors.grey : Colors.blueAccent, foregroundColor: Colors.white)),
                  ElevatedButton.icon(onPressed: _toggleWatched, icon: Icon(_isWatched ? Icons.check_circle : Icons.check_circle_outline), label: Text(_isWatched ? "Seen" : "Mark Seen"), style: ElevatedButton.styleFrom(backgroundColor: _isWatched ? Colors.green : Colors.grey[800], foregroundColor: Colors.white)),
                ]),
                const SizedBox(height: 20),
                Row(children: [const Icon(Icons.star, color: Colors.amber), const SizedBox(width: 8), Text("${widget.movie.rating}/10", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))]),
                const SizedBox(height: 20),
                const Text("OVERVIEW", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(widget.movie.overview, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.5)),
                const SizedBox(height: 30),
                const Text("YOU MIGHT ALSO LIKE", style: TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 15),
                SizedBox(
                  height: 200,
                  child: _isLoadingRecs ? const Center(child: CircularProgressIndicator()) : _recommendations.isEmpty ? const Center(child: Text("No recommendations found.", style: TextStyle(color: Colors.white54))) : ListView.builder(
                    scrollDirection: Axis.horizontal, itemCount: _recommendations.length,
                    itemBuilder: (context, index) {
                      final recMovie = _recommendations[index];
                      return GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => MovieDetailScreen(movie: recMovie))),
                        child: Container(width: 120, margin: const EdgeInsets.only(right: 10), child: Column(children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: recMovie.posterPath.isNotEmpty ? Image.network(recMovie.fullPosterUrl, fit: BoxFit.cover) : Container(color: Colors.white10))), const SizedBox(height: 5), Text(recMovie.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12))])),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 40),
              ]),
            ),
          )
        ],
      ),
    );
  }
}