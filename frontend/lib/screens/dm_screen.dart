import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/matte_theme.dart';

// ============================================================
// ORBIFON DIRECT MESSAGES — Full Implementation
// ============================================================
// Features:
// - List all conversations
// - Real-time messaging via WebSocket
// - Read/unread status
// - Conversation search
// ============================================================

class DMScreen extends StatefulWidget {
  const DMScreen({super.key});

  @override
  State<DMScreen> createState() => _DMScreenState();
}

class _DMScreenState extends State<DMScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> _conversations = [];
  bool _isLoading = true;
  WebSocketChannel? _wsChannel;

  @override
  void initState() {
    super.initState();
    _fetchConversations();
    _listenForRealtime();
  }

  Future<void> _fetchConversations() async {
    try {
      final userId = supabase.auth.currentUser!.id;

      final response = await supabase
          .from('conversations')
          .select('''
            *,
            user_1:profiles!user_1_id(username, full_name, avatar_url, campus_name),
            user_2:profiles!user_2_id(username, full_name, avatar_url, campus_name),
            messages (
              id, content, is_read, sender_id, created_at
            )
          ''')
          .or('user_1_id.eq.$userId,user_2_id.eq.$userId')
          .order('updated_at', ascending: false);

      setState(() {
        _conversations = response;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching conversations: $e');
      setState(() => _isLoading = false);
    }
  }

  void _listenForRealtime() {
    _wsChannel = WebSocketChannel.connect(
      Uri.parse('ws://localhost:8080/dm/global'),
    );

    _wsChannel!.stream.listen((message) {
      // Refresh conversations when new message arrives
      _fetchConversations();
    });
  }

  @override
  void dispose() {
    _wsChannel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        title: const Text(
          'Messages',
          style: TextStyle(fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
        ),
        centerTitle: false,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: OrbifonMatteTheme.textSecondary),
            onPressed: () => _showSearch(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _conversations.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  itemCount: _conversations.length,
                  itemBuilder: (context, index) {
                    return _buildConversationItem(_conversations[index]);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 64, color: OrbifonMatteTheme.borderDark),
          const SizedBox(height: 16),
          Text(
            "No conversations yet",
            style: TextStyle(
              fontSize: 18,
              color: OrbifonMatteTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Start chatting with your classmates",
            style: TextStyle(
              fontSize: 14,
              color: OrbifonMatteTheme.textSecondary.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationItem(dynamic conversation) {
    final userId = supabase.auth.currentUser!.id;
    final isUser1 = conversation['user_1_id'] == userId;
    final otherUser = isUser1 ? conversation['user_2'] : conversation['user_1'];
    final messages = conversation['messages'] as List? ?? [];
    final lastMessage = messages.isNotEmpty ? messages.last : null;
    final unreadCount = messages.where((m) => m['sender_id'] != userId && !(m['is_read'] ?? true)).length;

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            conversationId: conversation['id'],
            otherUser: otherUser,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: OrbifonMatteTheme.borderDark, width: 0.5)),
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 26,
              backgroundColor: OrbifonMatteTheme.borderDark,
              backgroundImage: NetworkImage(otherUser?['avatar_url'] ?? ''),
            ),
            const SizedBox(width: 14),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          otherUser?['username'] ?? 'Unknown',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: OrbifonMatteTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (lastMessage != null)
                        Text(
                          _formatTime(lastMessage['created_at']),
                          style: TextStyle(
                            fontSize: 12,
                            color: unreadCount > 0 ? OrbifonMatteTheme.accentPurple : OrbifonMatteTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lastMessage?['content'] ?? 'No messages yet',
                          style: TextStyle(
                            fontSize: 14,
                            color: unreadCount > 0
                                ? OrbifonMatteTheme.textPrimary
                                : OrbifonMatteTheme.textSecondary,
                            fontWeight: unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (unreadCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: OrbifonMatteTheme.accentPurple,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return '';
    final dt = DateTime.parse(timestamp);
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.day}/${dt.month}';
  }

  void _showSearch() {
    showSearch(context: context, delegate: _UserSearchDelegate(supabase));
  }
}

// ============================================================
// CHAT SCREEN
// ============================================================
class ChatScreen extends StatefulWidget {
  final String conversationId;
  final dynamic otherUser;

  const ChatScreen({super.key, required this.conversationId, required this.otherUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final supabase = Supabase.instance.client;
  final _messageController = TextEditingController();
  List<dynamic> _messages = [];
  bool _isLoading = true;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchMessages();
    _markAsRead();
  }

  Future<void> _fetchMessages() async {
    try {
      final response = await supabase
          .from('messages')
          .select('*')
          .eq('conversation_id', widget.conversationId)
          .order('created_at', ascending: true);

      setState(() {
        _messages = response;
        _isLoading = false;
      });

      // Scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      print('Error fetching messages: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead() async {
    try {
      await supabase.rpc('mark_messages_as_read', params: {
        'conv_id': widget.conversationId,
        'reader_id': supabase.auth.currentUser!.id,
      });
    } catch (e) {
      print('Error marking as read: $e');
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    final userId = supabase.auth.currentUser!.id;
    _messageController.clear();

    try {
      await supabase.from('messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': userId,
        'content': content,
      });

      setState(() {
        _messages.add({
          'id': 'temp-${DateTime.now().millisecondsSinceEpoch}',
          'content': content,
          'sender_id': userId,
          'is_read': false,
          'created_at': DateTime.now().toIso8601String(),
        });
      });

      // Send via WebSocket for real-time delivery
      // _wsChannel?.sink.add(jsonEncode({
      //   'type': 'message',
      //   'conversation_id': widget.conversationId,
      //   'content': content,
      // }));

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      print('Error sending message: $e');
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: OrbifonMatteTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: OrbifonMatteTheme.borderDark,
              backgroundImage: NetworkImage(widget.otherUser?['avatar_url'] ?? ''),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUser?['username'] ?? 'Unknown',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: OrbifonMatteTheme.textPrimary,
                    ),
                  ),
                  Text(
                    widget.otherUser?['campus_name'] ?? '',
                    style: const TextStyle(fontSize: 12, color: OrbifonMatteTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMine = msg['sender_id'] == supabase.auth.currentUser!.id;
                      return _buildMessageBubble(msg, isMine);
                    },
                  ),
          ),
          // Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: OrbifonMatteTheme.borderDark, width: 0.5)),
              color: OrbifonMatteTheme.backgroundDark,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(color: OrbifonMatteTheme.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle: const TextStyle(color: OrbifonMatteTheme.textSecondary),
                      filled: true,
                      fillColor: OrbifonMatteTheme.surfaceDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  decoration: BoxDecoration(
                    color: OrbifonMatteTheme.accentPurple,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 22),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(dynamic msg, bool isMine) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMine ? OrbifonMatteTheme.accentPurple : OrbifonMatteTheme.surfaceDark,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMine ? 16 : 4),
                bottomRight: Radius.circular(isMine ? 4 : 16),
              ),
            ),
            child: Text(
              msg['content'] ?? '',
              style: TextStyle(
                color: isMine ? Colors.white : OrbifonMatteTheme.textPrimary,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// USER SEARCH DELEGATE
// ============================================================
class _UserSearchDelegate extends SearchDelegate<String> {
  final SupabaseClient supabase;

  _UserSearchDelegate(this.supabase);

  @override
  ThemeData appBarTheme(BuildContext context) {
    return ThemeData(
      appBarTheme: const AppBarTheme(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        iconTheme: IconThemeData(color: OrbifonMatteTheme.textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: const TextStyle(color: OrbifonMatteTheme.textSecondary),
      ),
      scaffoldBackgroundColor: OrbifonMatteTheme.backgroundDark,
    );
  }

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _searchUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("No users found", style: TextStyle(color: OrbifonMatteTheme.textSecondary)));
        }
        return ListView.builder(
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final user = snapshot.data![index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: NetworkImage(user['avatar_url'] ?? ''),
              ),
              title: Text(user['username'], style: const TextStyle(color: OrbifonMatteTheme.textPrimary)),
              subtitle: Text(
                "${user['campus_name'] ?? ''} • ${user['bio'] ?? ''}",
                style: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 12),
              ),
              onTap: () async {
                close(context, '');
                await _startConversation(user['id'], context);
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return const Center(
        child: Text(
          "Search for students...",
          style: TextStyle(color: OrbifonMatteTheme.textSecondary),
        ),
      );
    }
    return buildResults(context);
  }

  Future<List<dynamic>> _searchUsers() async {
    final response = await supabase
        .from('profiles')
        .select('*')
        .ilike('username', '%$query%')
        .limit(20);
    return response;
  }

  Future<void> _startConversation(String otherUserId, BuildContext context) async {
    final userId = supabase.auth.currentUser!.id;
    final lowerId = userId.compareTo(otherUserId) < 0 ? userId : otherUserId;
    final higherId = userId.compareTo(otherUserId) < 0 ? otherUserId : userId;

    try {
      // Get or create conversation
      final convId = await supabase.rpc('get_or_create_conversation', params: {
        'user_a': lowerId,
        'user_b': higherId,
      });

      if (!context.mounted) return;

      // Get other user data
      final user = await supabase
          .from('profiles')
          .select('*')
          .eq('id', otherUserId)
          .single();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(conversationId: convId, otherUser: user),
        ),
      );
    } catch (e) {
      print('Error starting conversation: $e');
    }
  }
}
