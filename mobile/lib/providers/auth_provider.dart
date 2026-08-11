import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/network/api_client.dart';

class AuthState {
  final bool isLoggedIn;
  final bool isLoading;
  final String? error;
  final String? userName;
  final String? userEmail;
  final String? userRole;

  const AuthState({
    this.isLoggedIn = false,
    this.isLoading = true,
    this.error,
    this.userName,
    this.userEmail,
    this.userRole,
  });

  bool get isAuthenticated => isLoggedIn;

  AuthState copyWith({
    bool? isLoggedIn,
    bool? isLoading,
    String? error,
    String? userName,
    String? userEmail,
    String? userRole,
  }) =>
      AuthState(
        isLoggedIn: isLoggedIn ?? this.isLoggedIn,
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
  static const _credEmailKey = 'kuku_cred_email';
  static const _credHashKey = 'kuku_cred_hash';

  static String _hashPassword(String password) =>
      sha256.convert(utf8.encode('kukutrack_offline_v1:$password')).toString();

  Future<void> _init() async {
    final token = await getStoredToken();
    final userJson = await _storage.read(key: _userKey);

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

    state = const AuthState(isLoading: false);
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    final normalizedEmail = email.trim().toLowerCase();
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
          await _storage.write(key: _credEmailKey, value: normalizedEmail);
          await _storage.write(key: _credHashKey, value: _hashPassword(password));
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
      // Can't reach the server — fall back to the credentials cached from
      // this device's last successful online login for this account.
      final cachedEmail = await _storage.read(key: _credEmailKey);
      final cachedHash = await _storage.read(key: _credHashKey);
      final userJson = await _storage.read(key: _userKey);

      if (cachedEmail == normalizedEmail && cachedHash == _hashPassword(password) && userJson != null) {
        final user = jsonDecode(userJson) as Map;
        state = AuthState(
          isLoggedIn: true,
          isLoading: false,
          userName: user['name']?.toString(),
          userEmail: user['email']?.toString(),
          userRole: user['role']?.toString(),
        );
        return true;
      }

      state = state.copyWith(
        isLoading: false,
        error: cachedEmail == null
            ? 'Cannot reach server. Connect to the internet for your first sign-in.'
            : 'Cannot reach server, and these credentials don\'t match your last sign-in on this device.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await deleteToken();
    // Keep the cached profile + credential hash so this account can still
    // sign back in offline on this device — only the active session token
    // (which requires connectivity to reissue) is cleared.
    state = const AuthState(isLoading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (_) => AuthNotifier(),
);
