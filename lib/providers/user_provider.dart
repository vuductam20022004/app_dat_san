

import 'package:flutter/material.dart';
import 'package:app_dat_san_master/service/getProfileUser.dart';
import 'package:app_dat_san_master/models/user.dart';

class UserProvider with ChangeNotifier {
  User? _profileUser;
  bool _isLoading = true;

  User? get profileUser => _profileUser;
  bool get isLoading => _isLoading;

  Future<void> fetchProfileUsers() async {
    _isLoading = true;
    notifyListeners();

    try {
      _profileUser = await GetProfileUserApiService().fetchProfileUser();
    } catch (e) {
      print("Lỗi khi tải dữ liệu profile user: $e");
    }

    _isLoading = false;
    notifyListeners();
  }
}

