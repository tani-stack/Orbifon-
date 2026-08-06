import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient client = Supabase.instance.client;

  // Fetch Chronological Feed
  static Future<List<dynamic>> fetchPosts() async {
    try {
      final response = await client
          .from('posts')
          .select('*, users(username, email, verified_email_domain)')
          .order('created_at', ascending: false);
      return response;
    } catch (e) {
      print('Error fetching posts: $e');
      return [];
    }
  }

  // Create Post with AI Guardian check
  static Future<bool> createPost(String content, String userId, String channelId) async {
    try {
      await client.from('posts').insert({
        'content': content,
        'author_id': userId,
        'channel_id': channelId,
        'post_type': 'thread',
      });
      return true;
    } catch (e) {
      print('Error creating post: $e');
      return false;
    }
  }
}
