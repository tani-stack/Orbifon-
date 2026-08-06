import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_quill/flutter_quill.dart';

class NotepadScreen extends StatefulWidget {
  final String roomId;
  const NotepadScreen({super.key, required this.roomId});

  @override
  State<NotepadScreen> createState() => _NotepadScreenState();
}

class _NotepadScreenState extends State<NotepadScreen> {
  late WebSocketChannel _channel;
  final QuillController _controller = QuillController.basic();

  @override
  void initState() {
    super.initState();
    // Connect to Orbifon Workspace Server
    _channel = WebSocketChannel.connect(
      Uri.parse('ws://localhost:8080/notepad/${widget.roomId}'),
    );

    // Listen for changes from other users
    _channel.stream.listen((message) {
      // In a real implementation, you would decode Yjs/CRDT updates here
      print("Received update: $message");
    });

    // Send local changes to the server
    _controller.changes.listen((change) {
      // Send the delta to the server
      _channel.sink.add(change.toString());
    });
  }

  @override
  void dispose() {
    _channel.sink.close();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Physics Group Assignment"),
        actions: [
          const Center(child: Text("4 Online ", style: TextStyle(color: Colors.green))),
          const SizedBox(width: 10),
        ],
      ),
      body: Column(
        children: [
          QuillToolbar.simple(
            configurations: QuillSimpleToolbarConfigurations(
              controller: _controller,
              sharedConfigurations: const QuillSharedConfigurations(
                locale: Locale('en'),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: QuillEditor.basic(
                configurations: QuillEditorConfigurations(
                  controller: _controller,
                  readOnly: false,
                  sharedConfigurations: const QuillSharedConfigurations(
                    locale: Locale('en'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
