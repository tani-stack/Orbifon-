import 'dart:convert';
import 'package:http/http.dart' as http;

// ============================================================
// ORBIFON AI GUARDIAN SERVICE — Flutter Client
// ============================================================
// Calls the Orbifon AI Guardian API (Llama Guard 4 via Groq)
// for content moderation before posting.
// ============================================================

class AIGuardianService {
  static const String _baseUrl = 'http://localhost:8000';
  static final http.Client _client = http.Client();

  /// Check content against Llama Guard moderation
  /// Returns a map with 'blocked' (bool) and 'reason' (String)
  static Future<Map<String, dynamic>> checkContent(String content) async {
    try {
      final response = await _client.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text_body_arrays': [content],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'blocked': false,
          'reason': data['message'] ?? 'Content is safe',
          'model': data['model'] ?? 'Llama Guard',
        };
      } else if (response.statusCode == 400) {
        final data = jsonDecode(response.body);
        return {
          'blocked': true,
          'reason': data['reasons']?.join('; ') ?? 'Content blocked',
          'categories': data['categories'] ?? [],
          'model': data['model'] ?? 'Llama Guard',
        };
      } else {
        // API unreachable — fail-safe: allow content
        return {
          'blocked': false,
          'reason': 'Guardian offline — content allowed',
          'model': 'fail-safe',
        };
      }
    } catch (e) {
      // Network error — fail-safe: allow content
      return {
        'blocked': false,
        'reason': 'Guardian unreachable — content allowed',
        'model': 'fail-safe',
      };
    }
  }

  /// Check if the AI Guardian service is healthy
  static Future<bool> isHealthy() async {
    try {
      final response = await _client.get(Uri.parse('$_baseUrl/health'));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get guardian status
  static Future<Map<String, dynamic>?> getStatus() async {
    try {
      final response = await _client.get(Uri.parse('$_baseUrl/health'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
