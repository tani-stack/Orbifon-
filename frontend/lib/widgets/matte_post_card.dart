import 'package:flutter/material.dart';
import '../core/matte_theme.dart';

class MattePostCard extends StatelessWidget {
  final dynamic post;

  const MattePostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: OrbifonMatteTheme.matteContainer,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: OrbifonMatteTheme.borderDark,
                backgroundImage: NetworkImage(post['profiles']['avatar_url'] ?? ''),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['profiles']['username'],
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: OrbifonMatteTheme.textPrimary,
                      ),
                    ),
                    Text(
                      "${post['profiles']['campus_name']} • 2m ago",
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
          Text(
            post['content'],
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: OrbifonMatteTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _buildMatteAction(Icons.favorite_outline, post['likes_count'].toString()),
              const SizedBox(width: 20),
              _buildMatteAction(Icons.chat_bubble_outline, post['comments_count'].toString()),
              const Spacer(),
              const Icon(Icons.bookmark_border, color: OrbifonMatteTheme.textSecondary, size: 20),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatteAction(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 18, color: OrbifonMatteTheme.textSecondary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 13),
        ),
      ],
    );
  }
}
