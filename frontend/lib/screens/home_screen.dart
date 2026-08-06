import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/matte_post_card.dart';
import '../core/matte_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  Future<void> _fetchPosts() async {
    try {
      final response = await supabase
          .from('posts')
          .select('*, profiles(username, campus_name, avatar_url)')
          .order('created_at', ascending: false);
      
      setState(() {
        _posts = response;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching posts: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        title: const Text(
          'Orbifon',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -0.5),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.auto_awesome_outlined, color: OrbifonMatteTheme.textPrimary), onPressed: () {}),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchPosts,
              child: ListView.builder(
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  return MattePostCard(post: _posts[index]);
                },
              ),
            ),
      // BottomNavigationBar and FAB are now handled by MainNavigation
    );
  }
}
