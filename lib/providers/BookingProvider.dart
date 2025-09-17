


import 'package:flutter/material.dart';
import 'package:app_dat_san_master/models/Booking.dart';
import 'package:app_dat_san_master/service/BookingService.dart';

class BookingProvider extends ChangeNotifier {
  final BookingService _bookingService = BookingService();
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<bool> bookField(Booking booking) async {
    _isLoading = true;
    notifyListeners();

    final success = await _bookingService.createBooking(booking);

    _isLoading = false;
    notifyListeners();
    return success;
  }
}
