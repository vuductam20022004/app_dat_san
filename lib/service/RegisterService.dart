
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:app_dat_san_master/constants/constant_app.dart';

class RegisterService {
  Future<bool> registerUser({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('http://${AppConstant.baseUrl}:8080/api/user/register');

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "fullName": name,
        "phone": phone,
        "email": email,
        "matKhau": password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['success'] == true;
    }
    //email ton tai
    if (response.statusCode == 400) {
      final data = jsonDecode(response.body);
      return data['success'] == true;
    }
    else {
      throw Exception('Đăng ký thất bại');
    }
  }
}
