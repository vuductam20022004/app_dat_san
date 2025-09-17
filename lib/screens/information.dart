



import 'package:app_dat_san_master/models/user.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/providers/user_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:app_dat_san_master/constants/constant_app.dart';

class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}



class _ProfileScreenState extends State<ProfileScreen> {
  User? currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await context.read<UserProvider>().fetchProfileUsers();
      final user = context.read<UserProvider>().profileUser;
      if (user != null) {
        print("Tên: ${user.fullName}, Email: ${user.email}");
      }
      setState(() {
        currentUser = user;
        _isLoading = false;
      });
    });
  }


  @override
  Widget build(BuildContext context) {

    if (_isLoading || currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: Text("Thông tin người dùng")),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Image.asset(
          'assets/images/logo.png',  // Thay bằng logo của bạn
          height: 40,
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundImage: AssetImage('assets/images/avatar.jpg'), // Thay bằng ảnh đại diện
                ),
                SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentUser!.fullName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(Icons.email, color: Colors.grey, size: 16),
                        SizedBox(width: 4),
                        Text(currentUser!.email),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.phone, color: Colors.grey, size: 16),
                        SizedBox(width: 4),
                        Text(currentUser!.phone),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                ProfileMenuItem(icon: Icons.settings, text: "Thông tin cá nhân"),
                ProfileMenuItem(icon: Icons.mail, text: "Hộp thư"),
                ProfileMenuItem(icon: Icons.group, text: "Danh sách bạn bè"),
                ProfileMenuItem(icon: Icons.crop, text: "Thành viên sân"),
                ProfileMenuItem(icon: Icons.notifications, text: "Quản lý thông báo"),
                ProfileMenuItem(icon: Icons.support_agent, text: "Liên hệ hỗ trợ"),
                SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.teal, // Màu nền đỏ nhạt
                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: TextButton(
                      onPressed: () async {
                        // Xử lý đăng xuất
                        final prefs = await SharedPreferences.getInstance();
                        // final token = prefs.getString('auth_token');
                          final response = await http.post(
                              Uri.parse('http://${AppConstant.baseUrl}:8080/api/user/logout'));
                          if (response.statusCode == 200) {
                            // Xóa token ở local storage
                            await prefs.remove('auth_token');

                            // Điều hướng về màn hình login hoặc home
                            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: const [
                                    Icon(Icons.logout, color: Colors.white),
                                    SizedBox(width: 10),
                                    Text(
                                      'Đăng xuất thành công 🎉',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                                backgroundColor: Colors.teal,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                margin: const EdgeInsets.all(16),
                                duration: const Duration(seconds: 2),
                              ),
                            );


                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Đăng xuất thất bại')),
                            );
                          }

                      },

                      child: Text(
                        "Đăng xuất",
                        style: TextStyle(color: Colors.red, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String text;

  ProfileMenuItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.teal),
      title: Text(text),
      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: () {
        // Xử lý sự kiện chuyển trang
      },
    );
  }
}
