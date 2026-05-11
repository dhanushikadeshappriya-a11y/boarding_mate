import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  static const String _apiKey = "open-router-key";
  static const String _baseUrl = "https://openrouter.ai/api/v1/chat/completions";
  static const String _model = "openrouter/auto"; // Automatically finds the best available model

  static Future<Map<String, String>> getChatResponse(List<Map<String, String>> messages) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          "Authorization": "Bearer $_apiKey",
          "Content-Type": "application/json",
          "HTTP-Referer": "https://boardingmate.com", // Optional, for OpenRouter stats
          "X-Title": "Boarding Mate", // Optional
        },
        body: jsonEncode({
          "model": _model,
          "messages": messages,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'content': data['choices'][0]['message']['content'] ?? '',
          'model': data['model'] ?? 'Unknown Model'
        };
      } else {
        print("AI Error: ${response.body}");
        return {
          'content': "Sorry, I'm having trouble connecting to my brain right now.",
          'model': 'Error'
        };
      }
    } catch (e) {
      print("AI Exception: $e");
      return {
        'content': "Something went wrong. Please check your internet connection.",
        'model': 'Exception'
      };
    }
  }

}
