import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const CatDictionaryApp());
}

class CatDictionaryApp extends StatelessWidget {
  const CatDictionaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'The Real Cationary',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      home: const DictionaryHomePage(),
    );
  }
}

class DictionaryHomePage extends StatefulWidget {
  const DictionaryHomePage({super.key});

  @override
  State<DictionaryHomePage> createState() => _DictionaryHomePageState();
}

class _DictionaryHomePageState extends State<DictionaryHomePage> {
  User? _user;
  List<dynamic> _allCats = [];
  List<dynamic> _filteredCats = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((user) {
      setState(() => _user = user);
      if (user != null) _fetchViaGitHubAPI();
    });
  }

  Future<void> _fetchViaGitHubAPI() async {
    setState(() => _isLoading = true);
    const String gistId = '852c3991c747d943d4e13dc68a5b36d0';
    const String apiUrl = 'https://api.github.com/gists/$gistId';

    try {
      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final String content = data['files']['Cationary.json']['content'];
        setState(() {
          _allCats = jsonDecode(content);
          _filteredCats = _allCats;
        });
      }
    } catch (e) {
      debugPrint("API Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _runSearch(String query) {
    setState(() {
      _filteredCats = _allCats
          .where(
            (cat) => cat['breed'].toString().toLowerCase().contains(
              query.toLowerCase(),
            ),
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("🐈 The 71-Breed Cationary"),
        centerTitle: true,
        actions: [
          if (_user != null)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
        ],
      ),
      body: _user == null ? _buildLoginView() : _buildDictionaryView(),
    );
  }

  Widget _buildLoginView() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () =>
            FirebaseAuth.instance.signInWithPopup(GithubAuthProvider()),
        icon: const Icon(Icons.login),
        label: const Text("Login with GitHub"),
      ),
    );
  }

  Widget _buildDictionaryView() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: TextField(
            controller: _searchController,
            onChanged: _runSearch,
            decoration: InputDecoration(
              hintText: 'Search breed name...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              filled: true,
              fillColor: Colors.grey[100],
            ),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _filteredCats.length,
                  itemBuilder: (context, index) {
                    final cat = _filteredCats[index];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CatDetailScreen(cat: cat),
                        ),
                      ),
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 8,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            if (cat['image_url'] != null)
                              Image.network(
                                cat['image_url'],
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                // FIX: Handles CORS/404 errors in the list
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      height: 180,
                                      color: Colors.orange[50],
                                      child: const Icon(
                                        Icons.pets,
                                        color: Colors.orange,
                                        size: 40,
                                      ),
                                    ),
                              ),
                            ListTile(
                              title: Text(
                                cat['breed'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class CatDetailScreen extends StatelessWidget {
  final dynamic cat;
  const CatDetailScreen({super.key, required this.cat});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(cat['breed'])),
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (cat['image_url'] != null)
              Image.network(
                cat['image_url'],
                width: double.infinity,
                fit: BoxFit.contain,
                // FIX: Handles errors in the Detail View
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 300,
                  width: double.infinity,
                  color: Colors.grey[200],
                  child: const Icon(
                    Icons.broken_image,
                    size: 50,
                    color: Colors.grey,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat['breed'],
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    cat['pronunciation'] ?? '',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.orange[800],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Divider(height: 40),
                  const Text(
                    "About this breed:",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    cat['description'] ?? 'No description available.',
                    style: const TextStyle(fontSize: 17, height: 1.6),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
