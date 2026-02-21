import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/user_model.dart';

class ApiService {
  static const _tokenKey = 'fleetflow_token';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (withAuth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Future<http.Response> get(String url,
      {Map<String, String>? queryParams}) async {
    var uri = Uri.parse(url);
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }
    return http.get(uri, headers: await _headers());
  }

  static Future<http.Response> post(
      String url, Map<String, dynamic> body) async {
    return http.post(
      Uri.parse(url),
      headers: await _headers(),
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> patch(
      String url, Map<String, dynamic> body) async {
    return http.patch(
      Uri.parse(url),
      headers: await _headers(),
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> delete(String url) async {
    return http.delete(Uri.parse(url), headers: await _headers());
  }

  static Future<UserModel> getCurrentUser() async {
    final res = await get(ApiConfig.authRoles);

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);

      // handle both: {user:{}} OR direct {}
      final userJson =
          data is Map && data.containsKey('user') ? data['user'] : data;

      return UserModel.fromJson(userJson);
    } else {
      throw Exception('Failed to load user');
    }
  }
}
