import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../config/api_config.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _user;
  bool _loading = false;
  String? _error;

  UserModel? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiService.post(ApiConfig.authLogin, {'email': email, 'password': password});
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        await ApiService.setToken(data['token'] as String);
        _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        _error = null;
        notifyListeners();
        return true;
      }
      _error = data['error'] as String? ?? 'Login failed';
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Register and auto-login. Returns true on success.
  Future<bool> register(String email, String password, String fullName, int roleId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiService.post(ApiConfig.authRegister, {
        'email': email,
        'password': password,
        'full_name': fullName,
        'role_id': roleId,
      });
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 201) {
        await ApiService.setToken(data['token'] as String);
        _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        _error = null;
        notifyListeners();
        return true;
      }
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty && errors[0] is Map) {
        _error = (errors[0] as Map)['msg'] as String? ?? 'Invalid input';
      } else {
        _error = data['error'] as String? ?? 'Registration failed';
      }
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadUser() async {
    final token = await ApiService.getToken();
    if (token == null) {
      _user = null;
      notifyListeners();
      return;
    }
    try {
      final res = await ApiService.get(ApiConfig.authMe);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _user = UserModel.fromJson(data);
      } else {
        await ApiService.clearToken();
        _user = null;
      }
    } catch (_) {
      _user = null;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    await ApiService.clearToken();
    _user = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
