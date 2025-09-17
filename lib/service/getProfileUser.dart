

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app_dat_san_master/constants/constant_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_dat_san_master/models/user.dart';

class GetProfileUserApiService {
  final String baseUrl;

  GetProfileUserApiService({this.baseUrl = "http://${AppConstant.baseUrl}:8080"});

  // Lấy profile users
  Future<User> fetchProfileUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) throw Exception("Token không tồn tại trong storage");
      print(token);

      final uri = Uri.parse('$baseUrl/api/users/profile');

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return User.fromJson(data);
      } else {
        throw Exception('Không thể tải profile user (status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi khi gọi API: $e');
    }
  }
}
