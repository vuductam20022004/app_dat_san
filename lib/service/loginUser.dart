

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_dat_san_master/constants/constant_app.dart';

Future<bool> loginUser(String email, String password) async {
  final url = Uri.parse('http://${AppConstant.baseUrl}:8080/api/auth/login');

  final response = await http.post(
    url,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'email': email,
      'password': password,
    }),
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    final token = data['token'];

    if (token != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
      print("Token đã lưu: $token");
      return true;
    }
  }

  print("Đăng nhập thất bại: ${response.body}");
  return false;
}
