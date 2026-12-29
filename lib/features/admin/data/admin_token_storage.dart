import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AdminSession {
  const AdminSession({
    required this.id,
    required this.email,
    required this.fullName,
    required this.token,
  });

  final int id;
  final String email;
  final String fullName;
  final String token;

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'fullName': fullName,
        'token': token,
      };

  static AdminSession? fromJson(Map<String, dynamic>? map) {
    if (map == null) return null;
    final token = (map['token'] ?? '').toString();
    if (token.isEmpty) return null;
    return AdminSession(
      id: (map['id'] as num?)?.toInt() ?? 0,
      email: (map['email'] ?? '').toString(),
      fullName: (map['fullName'] ?? 'Admin Sàn').toString(),
      token: token,
    );
  }
}

class AdminTokenStorage {
  static const String _tokenKey = 'sportgo_admin_jwt';
  static const String _sessionKey = 'sportgo_admin_session';

  static Future<void> save(AdminSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, session.token);
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  static Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<AdminSession?> readSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AdminSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_sessionKey);
  }
}
