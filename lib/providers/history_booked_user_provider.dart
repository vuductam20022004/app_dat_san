







import 'package:flutter/material.dart';
import 'package:app_dat_san_master/service/GetHistoryBookedById.dart';

class HistoryBookedUserProvider with ChangeNotifier {
  List<dynamic> _featuredBooked = [];
  bool _isLoading = true;

  List<dynamic> get featuredBooked => _featuredBooked;
  bool get isLoading => _isLoading;

  Future<void> fetchBooked(int id) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await GetHistoryBookedById().fetchGetHistoryBookedById(id);
      _featuredBooked = data;
    } catch (e) {
      print("Lỗi khi tải dữ liệu lấy lịch sử đặt sân của user : $e");
    }
    _isLoading = false;
    notifyListeners();
  }
}

