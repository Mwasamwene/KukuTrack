import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

// Change this to your server's IP or domain.
// Physical device over WiFi → this PC's LAN IP  |  Android emulator → 10.0.2.2:5000
const String apiBaseUrl = 'http://192.168.1.11:5000/api';
const String _tokenKey = 'kuku_jwt';
const _storage = FlutterSecureStorage();
const _timeout = Duration(seconds: 20);

Future<String?> getStoredToken() => _storage.read(key: _tokenKey);
Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
Future<void> deleteToken() => _storage.delete(key: _tokenKey);

Future<Map<String, String>> _headers({bool auth = true}) async {
  final h = <String, String>{'Content-Type': 'application/json'};
  if (auth) {
    final token = await getStoredToken();
    if (token != null) h['Authorization'] = 'Bearer $token';
  }
  return h;
}

List<dynamic> _extractList(dynamic body) {
  if (body is List) return body;
  if (body is Map) {
    for (final key in [
      'data', 'farms', 'flocks', 'sales', 'items', 'tasks', 'records',
      'collections', 'logs', 'activities', 'eggs', 'events', 'alerts',
    ]) {
      if (body[key] is List) return body[key] as List;
    }
  }
  return [];
}

Future<List<dynamic>?> apiGetList(String path) async {
  try {
    final res = await http
        .get(Uri.parse('$apiBaseUrl$path'), headers: await _headers())
        .timeout(_timeout);
    if (res.statusCode == 200) return _extractList(jsonDecode(res.body));
    return null;
  } catch (_) {
    return null;
  }
}

Future<Map<String, dynamic>?> apiPost(String path, Map<String, dynamic> body,
    {bool auth = true}) async {
  try {
    final res = await http
        .post(Uri.parse('$apiBaseUrl$path'),
            headers: await _headers(auth: auth), body: jsonEncode(body))
        .timeout(_timeout);
    if (res.statusCode == 200 || res.statusCode == 201) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map && decoded['data'] is Map) return decoded['data'] as Map<String, dynamic>;
    }
    return null;
  } catch (_) {
    return null;
  }
}

Future<Map<String, dynamic>?> apiPut(String path, Map<String, dynamic> body) async {
  try {
    final res = await http
        .put(Uri.parse('$apiBaseUrl$path'),
            headers: await _headers(), body: jsonEncode(body))
        .timeout(_timeout);
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
    }
    return null;
  } catch (_) {
    return null;
  }
}

Future<Map<String, dynamic>?> apiPatch(String path, Map<String, dynamic> body) async {
  try {
    final res = await http
        .patch(Uri.parse('$apiBaseUrl$path'),
            headers: await _headers(), body: jsonEncode(body))
        .timeout(_timeout);
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
    }
    return null;
  } catch (_) {
    return null;
  }
}

Future<bool> apiCheckHealth() async {
  try {
    final res = await http
        .get(Uri.parse('${apiBaseUrl.replaceAll('/api', '')}/api/ping'))
        .timeout(const Duration(seconds: 5));
    return res.statusCode == 200;
  } catch (_) {
    return false;
  }
}
