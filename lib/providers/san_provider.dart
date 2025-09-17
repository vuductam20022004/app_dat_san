import 'package:flutter/material.dart';
import '../service/SanApiService.dart';

class SanProvider with ChangeNotifier {
  List<dynamic> _featuredCourts = [];
  bool _isLoading = true;

  List<dynamic> get featuredCourts => _featuredCourts;
  bool get isLoading => _isLoading;

  Future<void> fetchCourts() async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await SanApiService().fetchDanhSachSan();
      _featuredCourts = data;
    } catch (e) {
      print("Lỗi khi tải dữ liệu sân: $e");
    }
    _isLoading = false;
    notifyListeners();
  }
}
