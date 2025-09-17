



import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app_dat_san_master/constants/constant_app.dart';

class GetSlotOrderedByIdService {
  final String baseUrl;

  GetSlotOrderedByIdService({this.baseUrl = "http://${AppConstant.baseUrl}:8080"});

  // Hàm lấy slot dc dat theo id san
  Future<List<dynamic>> fetchGetSlotOrderedById(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/api/bookings/booked-fields')
          .replace(queryParameters: {'clubId': id.toString()});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Không thể tải lấy danh sách sân đã đặt (status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi khi gọi API: $e');
    }
  }
}
