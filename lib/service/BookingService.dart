import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app_dat_san_master/models/Booking.dart';
import 'package:app_dat_san_master/constants/constant_app.dart';


class BookingService {
  static const String _baseUrl = 'http://${AppConstant.baseUrl}:8080/api/bookings';

  Future<bool> createBooking(Booking booking) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(booking.toJson()),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print('Status code: ${response.statusCode}');
        print('Booking failed: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Error booking: $e');
      return false;
    }
  }
}