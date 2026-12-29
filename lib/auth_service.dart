import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const String serverUrl = 'http://127.0.0.1:5000';

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _tokenKey = 'atlas_user_session_token';

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
  }

  static Future<Map<String, dynamic>> sendCode({
    String? fullName,
    required String phone,
  }) async {
    final data = <String, dynamic>{
      'phone': phone,
    };

    if (fullName != null && fullName.trim().isNotEmpty) {
      data['full_name'] = fullName.trim();
    }

    final response = await http.post(
      Uri.parse('$serverUrl/auth/send-code'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 30));

    return _decode(response);
  }

  static Future<Map<String, dynamic>> verifyCode({
    required String phone,
    required String code,
  }) async {
    final response = await http.post(
      Uri.parse('$serverUrl/auth/verify-code'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phone': phone,
        'code': code,
      }),
    ).timeout(const Duration(seconds: 30));

    final result = _decode(response);

    final token = result['token'];
    if (token is String && token.isNotEmpty) {
      await saveToken(token);
    }

    return result;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('نشستی برای کاربر وجود ندارد');
    }

    final response = await http.get(
      Uri.parse('$serverUrl/auth/me'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 401) {
      await clearToken();
    }

    return _decode(response);
  }

  static Future<void> logout() async {
    final token = await getToken();

    if (token != null && token.isNotEmpty) {
      try {
        await http.post(
          Uri.parse('$serverUrl/auth/logout'),
          headers: {'Authorization': 'Bearer $token'},
        ).timeout(const Duration(seconds: 15));
      } finally {
        await clearToken();
      }
    } else {
      await clearToken();
    }
  }

  static Map<String, dynamic> _decode(http.Response response) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('پاسخ سرور قابل‌خواندن نیست');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['error']?.toString() ?? 'خطا در ارتباط با سرور',
      );
    }

    return decoded;
  }
}
