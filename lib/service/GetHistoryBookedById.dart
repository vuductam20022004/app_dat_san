






import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app_dat_san_master/constants/constant_app.dart';

class GetHistoryBookedById {
  final String baseUrl;

  GetHistoryBookedById({this.baseUrl = "http://${AppConstant.baseUrl}:8080"});

  // Hàm lấy lịch sử sân đã đặt theo ID người dùng
  Future<List<dynamic>> fetchGetHistoryBookedById(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/api/bookings/booked-user')
          .replace(queryParameters: {'idUser': id.toString()});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Không thể tải lấy lịch sử sân đã đặt của người dùng (status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi khi gọi API: $e');
    }
  }
}
