

import 'package:flutter/material.dart';
import 'package:app_dat_san_master/service/RegisterService.dart';

class RegisterProvider extends ChangeNotifier {
  final RegisterService _service = RegisterService();
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> register({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final success = await _service.registerUser(
        name: name,
        phone: phone,
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
