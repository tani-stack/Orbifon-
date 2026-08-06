import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/matte_theme.dart';

// ============================================================
// ORBIFON MATTE POST CARD — Real Data Binding with Likes
// ============================================================

class MattePostCard extends StatefulWidget {
  final dynamic post;
  final Function(String postId, bool isLiked) onLike;

  const MattePostCard({super.key, required this.post, required this.onLike});

  @override
  State<MattePostCard> createState() => _MattePostCardState();
}

class _MattePostCardState extends State<MattePostCard> {
  final supabase = Supabase.instance.client;
  bool _isLiked = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkIfLiked();
  }

  Future<void> _checkIfLiked() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await supabase
          .from('likes')
          .select('id')
          .eq('post_id', widget.post['id'])
          .eq('user_id', userId)
          .maybeSingle();

      if (mounted) setState(() => _isLiked = response != null);
    } catch (e) {
      // Silently fail
    }
  }

  Future<void> _handleLike() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    await widget.onLike(widget.post['id'], _isLiked);
    if (mounted) {
      setState(() => _isLiked = !_isLiked);
      setState(() => _isLoading = false);
    }
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return 'Now';
    final dt = DateTime.parse(timestamp);
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.post['profiles'] ?? {};
    final username = profile['username'] ?? 'Anonymous';
    final campusName = profile['campus_name'] ?? '';
    final avatarUrl = profile['avatar_url'] ?? '';
    final content = widget.post['content'] ?? '';
    final likesCount = widget.post['likes_count'] ?? 0;
    final commentsCount = widget.post['comments_count'] ?? 0;
    final createdAt = widget.post['created_at'];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: OrbifonMatteTheme.matteContainer,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Row
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: OrbifonMatteTheme.borderDark,
                backgroundImage: avatarUrl.isNotEmpty
                    ? NetworkImage(avatarUrl)
                    : null,
                child: avatarUrl.isEmpty
                    ? Text(
                        username.isNotEmpty ? username[0].toUpperCase() : '?',
                        style: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 14),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: OrbifonMatteTheme.textPrimary,
                      ),
                    ),
                    Text(
                      campusName.isNotEmpty ? '$campusName \u2022 ${_formatTimestamp(createdAt)}' : _formatTimestamp(createdAt),
                      style: const TextStyle(
                        color: OrbifonMatteTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_horiz, color: OrbifonMatteTheme.textSecondary, size: 20),
            ],
          ),
          const SizedBox(height: 14),
          // Content
          Text(
            content,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: OrbifonMatteTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          // Action Bar
          Row(
            children: [
              GestureDetector(
                onTap: _handleLike,
                child: Row(
                  children: [
                    Icon(
                      _isLiked ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: _isLiked ? Colors.redAccent : OrbifonMatteTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$likesCount',
                      style: TextStyle(
                        color: _isLiked ? Colors.redAccent : OrbifonMatteTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: _isLiked ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Row(
                children: [
                  const Icon(Icons.chat_bubble_outline, size: 18, color: OrbifonMatteTheme.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    '$commentsCount',
                    style: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
              const Spacer(),
              const Icon(Icons.bookmark_border, color: OrbifonMatteTheme.textSecondary, size: 20),
            ],
          ),
        ],
      ),
    );
  }
}
