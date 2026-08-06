import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================
// ORBIFON SUPABASE SERVICE — Helper Methods
// ============================================================
// Centralized service for all Supabase operations
// ============================================================

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  // ============================================================
  // AUTH
  // ============================================================
  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static String? get currentUserId => _client.auth.currentUser?.id;

  static Future<Map<String, dynamic>?> getCurrentProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;

    final response = await _client
        .from('profiles')
        .select('*')
        .eq('id', userId)
        .single();
    return response;
  }

  // ============================================================
  // FEED (Chronological — Anti-Algorithm)
  // ============================================================
  static Future<List<dynamic>> fetchPosts({int limit = 20, int offset = 0}) async {
    final response = await _client
        .from('posts')
        .select('*, profiles(username, campus_name, avatar_url)')
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return response;
  }

  static Future<void> createPost(String content) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    await _client.from('posts').insert({
      'author_id': userId,
      'content': content,
      'post_type': 'thread',
    });
  }

  // ============================================================
  // LIKES
  // ============================================================
  static Future<void> likePost(String postId) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _client.from('likes').upsert({
      'post_id': postId,
      'user_id': userId,
    });
  }

  static Future<void> unlikePost(String postId) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _client
        .from('likes')
        .delete()
        .eq('post_id', postId)
        .eq('user_id', userId);
  }

  static Future<bool> isPostLiked(String postId) async {
    final userId = currentUserId;
    if (userId == null) return false;

    final response = await _client
        .from('likes')
        .select('id')
        .eq('post_id', postId)
        .eq('user_id', userId)
        .maybeSingle();
    return response != null;
  }

  // ============================================================
  // FOLLOWS
  // ============================================================
  static Future<void> followUser(String userId) async {
    final currentId = currentUserId;
    if (currentId == null) return;

    await _client.from('follows').upsert({
      'follower_id': currentId,
      'following_id': userId,
    });
  }

  static Future<void> unfollowUser(String userId) async {
    final currentId = currentUserId;
    if (currentId == null) return;

    await _client
        .from('follows')
        .delete()
        .eq('follower_id', currentId)
        .eq('following_id', userId);
  }

  static Future<List<dynamic>> getFollowers(String userId) async {
    final response = await _client
        .from('follows')
        .select('follower_id, profiles!follower_id(username, avatar_url, campus_name)')
        .eq('following_id', userId);
    return response;
  }

  static Future<List<dynamic>> getFollowing(String userId) async {
    final response = await _client
        .from('follows')
        .select('following_id, profiles!following_id(username, avatar_url, campus_name)')
        .eq('follower_id', userId);
    return response;
  }

  // ============================================================
  // COMMENTS
  // ============================================================
  static Future<void> addComment(String postId, String content) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _client.from('comments').insert({
      'post_id': postId,
      'user_id': userId,
      'content': content,
    });
  }

  static Future<List<dynamic>> fetchComments(String postId) async {
    final response = await _client
        .from('comments')
        .select('*, profiles(username, avatar_url)')
        .eq('post_id', postId)
        .order('created_at', ascending: true);
    return response;
  }

  // ============================================================
  // DIRECT MESSAGING
  // ============================================================
  static Future<String> getOrCreateConversation(String otherUserId) async {
    final userId = currentUserId!;
    final lowerId = userId.compareTo(otherUserId) < 0 ? userId : otherUserId;
    final higherId = userId.compareTo(otherUserId) < 0 ? otherUserId : userId;

    final convId = await _client.rpc('get_or_create_conversation', params: {
      'user_a': lowerId,
      'user_b': higherId,
    });

    return convId as String;
  }

  static Future<void> sendMessage(String conversationId, String content) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': userId,
      'content': content,
    });
  }

  static Future<List<dynamic>> fetchMessages(String conversationId) async {
    final response = await _client
        .from('messages')
        .select('*')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
    return response;
  }

  // ============================================================
  // SEARCH
  // ============================================================
  static Future<List<dynamic>> searchUsers(String query) async {
    final response = await _client
        .from('profiles')
        .select('*')
        .ilike('username', '%$query%')
        .limit(20);
    return response;
  }

  // ============================================================
  // HUBS
  // ============================================================
  static Future<List<dynamic>> fetchHubs() async {
    final response = await _client
        .from('hubs')
        .select('*')
        .order('name');
    return response;
  }

  // ============================================================
  // NOTIFICATIONS
  // ============================================================
  static Future<int> getUnreadNotificationCount() async {
    final userId = currentUserId;
    if (userId == null) return 0;

    final response = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);
    return response.length;
  }

  // ============================================================
  // PROFILE UPDATE
  // ============================================================
  static Future<void> updateProfile(Map<String, dynamic> data) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _client
        .from('profiles')
        .update(data)
        .eq('id', userId);
  }
}
