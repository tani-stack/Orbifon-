import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/matte_post_card.dart';
import '../core/matte_theme.dart';
import '../core/ai_guardian_service.dart';

// ============================================================
// ORBIFON HOME SCREEN — Anti-Algorithm Chronological Feed
// ============================================================
// Features:
// - Latest-first chronological feed (no algorithm)
// - Like / Unlike posts
// - Create post with AI Guardian moderation
// - Pull-to-refresh
// - Infinite scroll
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> _posts = [];
  bool _isLoading = true;
  bool _isPosting = false;
  final _scrollController = ScrollController();
  int _page = 0;
  static const int _pageSize = 20;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (_hasMore && !_isLoading) {
        _loadMorePosts();
      }
    }
  }

  Future<void> _fetchPosts() async {
    try {
      final response = await supabase
          .from('posts')
          .select('*, profiles(username, campus_name, avatar_url)')
          .order('created_at', ascending: false)
          .range(0, _pageSize - 1);

      setState(() {
        _posts = response;
        _isLoading = false;
        _page = 1;
        _hasMore = response.length == _pageSize;
      });
    } catch (e) {
      print('Error fetching posts: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMorePosts() async {
    if (!_hasMore) return;
    setState(() => _isLoading = true);

    try {
      final start = _page * _pageSize;
      final end = start + _pageSize - 1;

      final response = await supabase
          .from('posts')
          .select('*, profiles(username, campus_name, avatar_url)')
          .order('created_at', ascending: false)
          .range(start, end);

      setState(() {
        _posts.addAll(response);
        _isLoading = false;
        _page++;
        _hasMore = response.length == _pageSize;
      });
    } catch (e) {
      print('Error loading more: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showCreatePostDialog() async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OrbifonMatteTheme.surfaceDark,
        title: const Text(
          'Create Post',
          style: TextStyle(color: OrbifonMatteTheme.textPrimary, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLines: 5,
          style: const TextStyle(color: OrbifonMatteTheme.textPrimary),
          decoration: const InputDecoration(
            hintText: "What's on your mind?",
            hintStyle: TextStyle(color: OrbifonMatteTheme.textSecondary),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: OrbifonMatteTheme.borderDark),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: OrbifonMatteTheme.accentPurple),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: OrbifonMatteTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: _isPosting
                ? null
                : () => _createPost(controller.text, context),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbifonMatteTheme.accentPurple,
              foregroundColor: Colors.white,
            ),
            child: _isPosting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Post'),
          ),
        ],
      ),
    );
  }

  Future<void> _createPost(String content, BuildContext context) async {
    if (content.trim().isEmpty) return;

    setState(() => _isPosting = true);
    Navigator.pop(context); // Close dialog first

    try {
      // Step 1: AI Guardian Check
      final guardianResult = await AIGuardianService.checkContent(content);

      if (guardianResult['blocked'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(guardianResult['reason'] ?? 'Content blocked by AI Guardian'),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        setState(() => _isPosting = false);
        return;
      }

      // Step 2: Create post
      final userId = supabase.auth.currentUser!.id;

      await supabase.from('posts').insert({
        'author_id': userId,
        'content': content.trim(),
        'post_type': 'thread',
      });

      // Step 3: Refresh feed
      await _fetchPosts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Post created successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print('Error creating post: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create post'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  Future<void> _toggleLike(String postId, bool isLiked) async {
    final userId = supabase.auth.currentUser!.id;

    try {
      if (isLiked) {
        await supabase
            .from('likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);
      } else {
        await supabase.from('likes').insert({
          'post_id': postId,
          'user_id': userId,
        });
      }
      // Refresh to get updated count
      await _fetchPosts();
    } catch (e) {
      print('Error toggling like: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        title: const Text(
          'Orbifon',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -0.5, color: OrbifonMatteTheme.textPrimary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: OrbifonMatteTheme.textSecondary),
            onPressed: () {},
          ),
        ],
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _posts.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchPosts,
                  color: OrbifonMatteTheme.accentPurple,
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _posts.length + (_hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _posts.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      return MattePostCard(
                        post: _posts[index],
                        onLike: _toggleLike,
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreatePostDialog,
        backgroundColor: OrbifonMatteTheme.accentPurple,
        elevation: 4,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timeline_outlined, size: 64, color: OrbifonMatteTheme.borderDark),
          const SizedBox(height: 16),
          const Text(
            "No posts yet",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: OrbifonMatteTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Be the first to post!",
            style: TextStyle(
              fontSize: 14,
              color: OrbifonMatteTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
