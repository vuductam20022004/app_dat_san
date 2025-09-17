




import 'package:flutter/material.dart';
import 'package:app_dat_san_master/service/GetSlotOrderedById.dart';

class OrderedSlotProvider with ChangeNotifier {
  List<dynamic> _featuredOrderSlot = [];
  bool _isLoading = true;

  List<dynamic> get featuredOrderSlot => _featuredOrderSlot;
  bool get isLoading => _isLoading;

  Future<void> fetchOrderSlot(int id) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await GetSlotOrderedByIdService().fetchGetSlotOrderedById(id);
      _featuredOrderSlot = data;
    } catch (e) {
      print("Lỗi khi tải dữ liệu lấy các slot đã đặt : $e");
    }
    _isLoading = false;
    notifyListeners();
  }
}

