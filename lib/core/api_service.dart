import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'platform_base_url_stub.dart'
    if (dart.library.io) 'platform_base_url_io.dart';

class ApiService {
  // Smart detection of local IP address based on platform
  static String get baseUrl {
    const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredBaseUrl.isNotEmpty) {
      return configuredBaseUrl;
    }

    return defaultBaseUrl();
  }

  // Common response handler to throw clean exceptions on error
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final body = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      final String message = body['detail'] ?? 'Произошла ошибка сервера';
      throw Exception(message);
    }
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required int age,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'age': age,
          'email': email,
          'password': password,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> verify({
    required String email,
    required String code,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'code': code,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> forgotPassword({
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'code': code,
          'new_password': newPassword,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> getProfile(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/user/profile?email=$email'),
        headers: {'Content-Type': 'application/json'},
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String email,
    required String name,
    required int age,
    required String avatarUrl,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/user/profile/update'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'name': name,
          'age': age,
          'avatar_url': avatarUrl,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> addXp({
    required String email,
    required int xp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/user/profile/add-xp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'xp': xp,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> completeLesson({
    required String email,
    required String lessonId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/user/progress/complete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'lesson_id': lessonId,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<List<dynamic>> fetchCompletedLessons(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/user/progress?email=$email'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body);
        return body['completed_lessons'] as List<dynamic>;
      } else {
        final body = jsonDecode(response.body);
        final String message = body['detail'] ?? 'Произошла ошибка сервера';
        throw Exception(message);
      }
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<List<dynamic>> fetchLessons(String level) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/lessons?level=$level'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as List<dynamic>;
      } else {
        final body = jsonDecode(response.body);
        final String message = body['detail'] ?? 'Произошла ошибка сервера';
        throw Exception(message);
      }
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> fetchLessonContent(String category) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/lessons/$category/content'),
        headers: {'Content-Type': 'application/json'},
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<List<dynamic>> fetchLessonQuestions(String category) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/lessons/$category/questions'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as List<dynamic>;
      } else {
        final body = jsonDecode(response.body);
        final String message = body['detail'] ?? 'Произошла ошибка сервера';
        throw Exception(message);
      }
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> verifyVoice(String filePath, String expectedText) async {
    try {
      final uri = Uri.parse('$baseUrl/api/voice/verify');
      final request = http.MultipartRequest('POST', uri);
      
      request.fields['expected_text'] = expectedText;
      if (kIsWeb || filePath.startsWith('blob:')) {
        final audioResponse = await http.get(Uri.parse(filePath));
        if (audioResponse.statusCode < 200 || audioResponse.statusCode >= 300) {
          throw Exception('Не удалось прочитать записанный звук');
        }
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            audioResponse.bodyBytes,
            filename: 'voice.webm',
          ),
        );
      } else {
        request.files.add(await http.MultipartFile.fromPath('file', filePath));
      }
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static Future<Map<String, dynamic>> getAiExplanation({
    required String questionText,
    required String questionType,
    required String expectedText,
    required String selectedAnswer,
    required String correctAnswer,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/ai/explain'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'question_text': questionText,
          'question_type': questionType,
          'expected_text': expectedText,
          'selected_answer': selectedAnswer,
          'correct_answer': correctAnswer,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception(_cleanErrorMessage(e.toString()));
    }
  }

  static String _cleanErrorMessage(String rawError) {
    if (rawError.contains('Connection refused') || rawError.contains('SocketException')) {
      return 'Не удалось подключиться к серверу. Убедитесь, что Python бэкенд запущен на порту 8000.';
    }
    // Strip "Exception: " prefix if present
    if (rawError.startsWith('Exception: ')) {
      return rawError.substring(11);
    }
    return rawError;
  }
}
