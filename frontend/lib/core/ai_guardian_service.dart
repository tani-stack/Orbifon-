import 'dart:convert';
import 'package:http/http.dart' as http;

class AIGuardianService {
  static const String _baseUrl = 'http://localhost:8000'; // Deno Edge Function URL

  static Future<Map<String, dynamic>> checkContent(String content) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text_body_arrays': [content],
        }),
      );

      if (response.statusCode == 200) {
        return {'blocked': false};
      } else {
        final data = jsonDecode(response.body);
        return {
          'blocked': true,
          'reason': data['reason'] ?? 'Content blocked by AI Guardian',
        };
      }
    } catch (e) {
      // If AI Guardian is offline, we might want to fail-safe or block
      return {'blocked': false}; 
    }
  }
}
