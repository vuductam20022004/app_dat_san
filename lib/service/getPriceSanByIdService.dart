

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app_dat_san_master/constants/constant_app.dart';

class GetPriceSanByIdService{
  final String baseUrl;

  GetPriceSanByIdService({this.baseUrl = "http://${AppConstant.baseUrl}:8080"});

  // Hàm lấy danh sách sân
  Future<List<dynamic>> fetchGetPriceSan(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/api/fields/${id}/prices');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Không thể tải danh sách sân (status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi khi gọi API: $e');
    }
  }
}
