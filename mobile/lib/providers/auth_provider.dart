import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/network/api_client.dart';

class AuthState {
  final bool isLoggedIn;
  final bool isOfflineMode;
  final bool isLoading;
  final String? error;
  final String? userName;
  final String? userEmail;
  final String? userRole;

  const AuthState({
    this.isLoggedIn = false,
    this.isOfflineMode = false,
    this.isLoading = true,
    this.error,
    this.userName,
    this.userEmail,
    this.userRole,
  });

  bool get isAuthenticated => isLoggedIn || isOfflineMode;

  AuthState copyWith({
    bool? isLoggedIn,
    bool? isOfflineMode,
    bool? isLoading,
    String? error,
    String? userName,
    String? userEmail,
    String? userRole,
  }) =>
      AuthState(
        isLoggedIn: isLoggedIn ?? this.isLoggedIn,
        isOfflineMode: isOfflineMode ?? this.isOfflineMode,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        userName: userName ?? this.userName,
        userEmail: userEmail ?? this.userEmail,
        userRole: userRole ?? this.userRole,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _init();
  }

  static const _storage = FlutterSecureStorage();
  static const _userKey = 'kuku_user';
  static const _offlineKey = 'kuku_offline';

  Future<void> _init() async {
    final token = await getStoredToken();
    final userJson = await _storage.read(key: _userKey);
    final offlineMode = await _storage.read(key: _offlineKey);

    if (token != null && userJson != null) {
      try {
        final user = jsonDecode(userJson) as Map;
        state = AuthState(
          isLoggedIn: true,
          isLoading: false,
          userName: user['name']?.toString(),
          userEmail: user['email']?.toString(),
          userRole: user['role']?.toString(),
        );
        return;
      } catch (_) {}
    }

    if (offlineMode == 'true') {
      state = const AuthState(isOfflineMode: true, isLoading: false);
      return;
    }

    state = const AuthState(isLoading: false);
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await http
          .post(
            Uri.parse('$apiBaseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final token = data['token'] as String?;
        final user = data['user'] as Map<String, dynamic>?;
        if (token != null) {
          await saveToken(token);
          await _storage.write(key: _userKey, value: jsonEncode(user));
          await _storage.delete(key: _offlineKey);
          state = AuthState(
            isLoggedIn: true,
            isLoading: false,
            userName: user?['name']?.toString(),
            userEmail: user?['email']?.toString(),
            userRole: user?['role']?.toString(),
          );
          return true;
        }
      }

      final body = jsonDecode(res.body) as Map;
      state = state.copyWith(
        isLoading: false,
        error: (body['error'] ?? body['message'])?.toString() ?? 'Login failed',
      );
      return false;
    } catch (_) {
      state = state.copyWith(isLoading: false, error: 'Cannot reach server');
      return false;
    }
  }

  Future<void> useOfflineMode() async {
    await _storage.write(key: _offlineKey, value: 'true');
    state = const AuthState(isOfflineMode: true, isLoading: false);
  }

  Future<void> logout() async {
    await deleteToken();
    await _storage.delete(key: _userKey);
    await _storage.delete(key: _offlineKey);
    state = const AuthState(isLoading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (_) => AuthNotifier(),
);
