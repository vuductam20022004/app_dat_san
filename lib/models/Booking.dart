
import 'package:app_dat_san_master/models/BookingDetail.dart';

class Booking {
  final int userId;
  final int clubId;
  final String bookingDate;
  final int totalHour;
  final int totalPrice;
  final String paymentMethod;
  final List<BookingDetail> details;

  Booking({
    required this.userId,
    required this.clubId,
    required this.bookingDate,
    required this.totalHour,
    required this.totalPrice,
    required this.paymentMethod,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'clubId': clubId,
    'bookingDate': bookingDate,
    'totalHour': totalHour,
    'totalPrice': totalPrice,
    'paymentMethod': paymentMethod,
    'details': details.map((e) => e.toJson()).toList(),
  };
  @override
  String toString() => toJson().toString();
}