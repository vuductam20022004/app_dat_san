

import 'package:flutter/material.dart';
import '../service/getPriceSanByIdService.dart';

class PriceProvider with ChangeNotifier {
  List<dynamic> _featuredPrices = [];
  bool _isLoading = true;

  List<dynamic> get featuredPrices => _featuredPrices;
  bool get isLoading => _isLoading;

  Future<void> fetchPrice(int id) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await GetPriceSanByIdService().fetchGetPriceSan(id);
      _featuredPrices = data;
    } catch (e) {
      print("Lỗi khi tải dữ liệu lay price: $e");
    }
    _isLoading = false;
    notifyListeners();
  }
}


// import 'package:flutter/material.dart';
// import 'package:app_dat_san_master/models/PriceRange.dart';
//
// class PriceProvider extends ChangeNotifier {
//   List<PriceRange> _priceRanges = [];
//   Set<Offset> _selectedSlots = {};
//
//   List<PriceRange> get priceRanges => _priceRanges;
//   Set<Offset> get selectedSlots => _selectedSlots;
//
//   // Hàm fetch API
//   Future<void> fetchPrice(int id) async {
//     try {
//       // TODO: Replace bằng API thực tế của bạn
//       // Dữ liệu mẫu trả về từ API
//       final apiResponse = [
//         {"nameField": "A1", "timeRange": "05:00-12:00", "price": 120000},
//         {"nameField": "A1", "timeRange": "12:00-18:00", "price": 110000},
//         {"nameField": "A1", "timeRange": "18:00-23:00", "price": 150000},
//         // Thêm các sân khác...
//       ];
//
//       _priceRanges = apiResponse.map((e) => PriceRange.fromJson(e)).toList();
//       notifyListeners();
//     } catch (e) {
//       print('Error fetching price: $e');
//     }
//   }
//
//   void selectSlot(Offset slot) {
//     if (_selectedSlots.contains(slot)) {
//       _selectedSlots.remove(slot);
//     } else {
//       _selectedSlots.add(slot);
//     }
//     notifyListeners();
//   }
//
//   void clearSelectedSlots() {
//     _selectedSlots.clear();
//     notifyListeners();
//   }
//
//   double getPriceForSlot(int row, int col, List<String> courts, List<String> timeSlots) {
//     if (row >= courts.length || col >= timeSlots.length) return 0;
//
//     String field = courts[row];
//     String time = timeSlots[col];
//
//     final matched = _priceRanges.where((e) => e.nameField == field).toList();
//
//     for (var priceRange in matched) {
//       List<String> times = priceRange.timeRange.split('-');
//       if (times.length == 2) {
//         if (_isTimeInRange(time, times[0], times[1])) {
//           // Trả về đơn giá theo 1 slot 30 phút
//           return (priceRange.price / ((DateTime.parse('2020-01-01 ' + times[1]).difference(DateTime.parse('2020-01-01 ' + times[0])).inMinutes) / 30));
//         }
//       }
//     }
//     return 0;
//   }
//
//   bool _isTimeInRange(String target, String start, String end) {
//     final targetTime = DateTime.parse('2020-01-01 $target');
//     final startTime = DateTime.parse('2020-01-01 $start');
//     final endTime = DateTime.parse('2020-01-01 $end');
//     return targetTime.isAfter(startTime) && targetTime.isBefore(endTime) || targetTime.isAtSameMomentAs(startTime);
//   }
// }
