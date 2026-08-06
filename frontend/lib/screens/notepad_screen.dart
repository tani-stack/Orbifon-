import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/matte_theme.dart';

// ============================================================
// ORBIFON COLLABORATIVE NOTEPAD
// ============================================================
// Features:
// - Real-time collaborative text editing
// - Online presence (who is in the room)
// - Typing indicators
// - Auto-reconnect on disconnect
// ============================================================

class NotepadScreen extends StatefulWidget {
  final String roomId;
  const NotepadScreen({super.key, required this.roomId});

  @override
  State<NotepadScreen> createState() => _NotepadScreenState();
}

class _NotepadScreenState extends State<NotepadScreen> {
  final supabase = Supabase.instance.client;
  late TextEditingController _controller;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _subscription;
  bool _isConnected = false;
  Timer? _typingTimer;
  List<Map<String, dynamic>> _onlineUsers = [];
  List<String> _typingUsers = [];
  bool _isLocallyEditing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _connectWebSocket();
  }

  void _connectWebSocket() {
    try {
      _wsChannel = WebSocketChannel.connect(
        Uri.parse('ws://localhost:8080'),
      );

      _subscription = _wsChannel!.stream.listen(
        (message) {
          _handleMessage(message);
        },
        onError: (error) {
          print('WebSocket error: $error');
          if (mounted) setState(() => _isConnected = false);
        },
        onDone: () {
          if (mounted) setState(() => _isConnected = false);
          // Auto-reconnect after 3 seconds
          Future.delayed(const Duration(seconds: 3), () {
            if (mounted) _connectWebSocket();
          });
        },
      );
    } catch (e) {
      print('Connection error: $e');
    }
  }

  void _handleMessage(dynamic rawMessage) {
    try {
      final data = jsonDecode(rawMessage);
      switch (data['type']) {
        case 'welcome':
          if (mounted) setState(() => _isConnected = true);
          _sendJoin();
          break;
        case 'joined':
          if (mounted) setState(() {
            _onlineUsers = List<Map<String, dynamic>>.from(data['users'] ?? []);
          });
          break;
        case 'user_joined':
          if (mounted) setState(() {
            _onlineUsers.add({
              'username': data['username'],
              'user_id': data['user_id'],
            });
          });
          break;
        case 'user_left':
          if (mounted) setState(() {
            _onlineUsers.removeWhere((u) => u['user_id'] == data['user_id']);
          });
          break;
        case 'presence_update':
          if (mounted) setState(() {
            _onlineUsers = List<Map<String, dynamic>>.from(data['users'] ?? []);
          });
          break;
        case 'text_update':
          if (!_isLocallyEditing) {
            _isLocallyEditing = true;
            final currentPos = _controller.selection;
            _controller.text = data['content'] ?? '';
            _controller.selection = currentPos;
            _isLocallyEditing = false;
          }
          break;
        case 'typing':
          if (mounted) setState(() {
            if (data['isTyping'] == true) {
              final username = data['username'] ?? 'Someone';
              if (!_typingUsers.contains(username)) {
                _typingUsers.add(username);
              }
            } else {
              _typingUsers.remove(data['username']);
            }
          });
          break;
      }
    } catch (e) {
      // Not JSON — ignore
    }
  }

  void _sendJoin() {
    final user = supabase.auth.currentUser;
    _wsChannel?.sink.add(jsonEncode({
      'type': 'join',
      'room_id': widget.roomId,
      'user_id': user?.id,
      'username': user?.userMetadata?['username'] ?? 'Anonymous',
    }));
  }

  void _onTextChanged(String text) {
    if (_isLocallyEditing) return;

    // Send text update to all collaborators
    _wsChannel?.sink.add(jsonEncode({
      'type': 'text_update',
      'content': text,
    }));

    // Typing indicator
    _wsChannel?.sink.add(jsonEncode({
      'type': 'typing',
      'isTyping': true,
    }));

    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      _wsChannel?.sink.add(jsonEncode({
        'type': 'typing',
        'isTyping': false,
      }));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _subscription?.cancel();
    _wsChannel?.sink.close();
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        title: const Text(
          'Notepad',
          style: TextStyle(fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
        ),
        elevation: 0,
        actions: [
          // Connection Status
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _isConnected ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isConnected ? Icons.circle : Icons.circle_outlined,
                      size: 8,
                      color: _isConnected ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isConnected ? 'Live' : 'Offline',
                      style: TextStyle(
                        fontSize: 11,
                        color: _isConnected ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Online Users Bar
          if (_onlineUsers.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: OrbifonMatteTheme.borderDark, width: 0.5)),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _onlineUsers.map((user) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.circle, size: 8, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            user['username'] ?? 'User',
                            style: const TextStyle(
                              fontSize: 12,
                              color: OrbifonMatteTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          // Typing Indicator
          if (_typingUsers.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.edit, size: 14, color: OrbifonMatteTheme.accentPurple),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${_typingUsers.join(", ")} ${_typingUsers.length == 1 ? "is" : "are"} typing...',
                      style: TextStyle(
                        fontSize: 12,
                        color: OrbifonMatteTheme.accentPurple,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Text Editor
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _controller,
                onChanged: _onTextChanged,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(
                  color: OrbifonMatteTheme.textPrimary,
                  fontSize: 16,
                  height: 1.6,
                ),
                decoration: const InputDecoration(
                  hintText: 'Start writing... Everyone in this room can see your changes in real-time.',
                  hintStyle: TextStyle(color: OrbifonMatteTheme.textSecondary),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
