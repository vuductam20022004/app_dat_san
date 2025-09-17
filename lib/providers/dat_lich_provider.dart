import 'package:flutter/material.dart';
import 'dart:ui';

class DatLichProvider extends ChangeNotifier {
  Set<Offset> _selectedSlots = {};

  Set<Offset> get selectedSlots => _selectedSlots;

  void toggleSlot(int row, int col) {
    final pos = Offset(row.toDouble(), col.toDouble());
    if (_selectedSlots.contains(pos)) {
      _selectedSlots.remove(pos);
    } else {
      _selectedSlots.add(pos);
    }
    notifyListeners(); // báo cho UI biết cần update
  }

  void clearSlots() {
    _selectedSlots.clear();
    notifyListeners();
  }
}
