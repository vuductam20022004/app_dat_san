import 'package:flutter/material.dart';
import 'package:app_dat_san_master/screens/login_screen.dart';
import 'package:app_dat_san_master/providers/RegisterProvider.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _passwordsNotMatch = false;

  bool _showNameError = false;
  bool _showPhoneError = false;
  bool _showEmailError = false;
  bool _showPasswordError = false;
  bool _showConfirmPasswordError = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text('Đăng ký'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 40),
                Center(
                  child: Image.asset(
                    'assets/images/logo3.png',
                    height: 100,
                    fit: BoxFit.contain,
                  ),
                ),
                SizedBox(height: 20),
                _buildTextField("Họ và tên", _nameController, _showNameError),
                _buildTextField("Số điện thoại", _phoneController, _showPhoneError, keyboardType: TextInputType.phone),
                _buildTextField("Email", _emailController, _showEmailError, keyboardType: TextInputType.emailAddress),
                _buildPasswordField(),
                _buildConfirmPasswordField(),
                SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text("Đăng ký", style: TextStyle(fontSize: 18)),
                  ),
                ),
                SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => LoginScreen()),
                      );
                    },
                    child: RichText(
                      text: TextSpan(
                        text: "Bạn đã có tài khoản? ",
                        style: TextStyle(color: Colors.grey),
                        children: [
                          TextSpan(
                            text: "Đăng nhập!",
                            style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, bool showError, {bool isPassword = false, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.grey.shade200,
          errorText: showError ? 'Vui lòng không để trống trường này!' : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          suffixIcon: isPassword ? Icon(Icons.visibility_off) : null,
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        decoration: InputDecoration(
          hintText: "Mật khẩu",
          filled: true,
          fillColor: Colors.grey.shade200,
          errorText: _showPasswordError ? 'Vui lòng không để trống trường này!' : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          suffixIcon: IconButton(
            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
            onPressed: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmPasswordField() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: _confirmPasswordController,
        obscureText: _obscureConfirmPassword,
        decoration: InputDecoration(
          hintText: "Nhập lại Mật khẩu!",
          filled: true,
          fillColor: Colors.grey.shade200,
          errorText: _showConfirmPasswordError
              ? 'Vui lòng không để trống trường này!'
              : (_passwordsNotMatch ? 'Mật khẩu nhập lại không khớp!' : null),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          suffixIcon: IconButton(
            icon: Icon(_obscureConfirmPassword ? Icons.visibility_off : Icons.visibility),
            onPressed: () {
              setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              });
            },
          ),
        ),
      ),
    );
  }

  void _handleRegister() {
    setState(() {
      _showNameError = _nameController.text.isEmpty;
      _showPhoneError = _phoneController.text.isEmpty;
      _showEmailError = _emailController.text.isEmpty;
      _showPasswordError = _passwordController.text.isEmpty;
      _showConfirmPasswordError = _confirmPasswordController.text.isEmpty;
    });
    // Kiểm tra mật khẩu nhập lại có khớp không
    _passwordsNotMatch = _passwordController.text != _confirmPasswordController.text;

    final provider = Provider.of<RegisterProvider>(context, listen: false);

    if (!_showNameError && !_showPhoneError && !_showEmailError && !_showPasswordError && !_showConfirmPasswordError) {
      // Xử lý đăng ki
      provider.register(
        name: _nameController.text,
        phone: _phoneController.text,
        email: _emailController.text,
        password: _passwordController.text,
      ).then((success) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '🎉 Đăng ký thành công!',
                style: TextStyle(fontSize: 16),
              ),
              backgroundColor: Colors.teal,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: Duration(seconds: 4),
            ),
          );
          // Chờ 2s cho người dùng thấy thông báo, rồi điều hướng
          // await Future.delayed(Duration(seconds: 2));

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => LoginScreen()),
          );

        } else {
          final error = provider.error ?? "Đăng ký thất bại! Email đã tồn tại";
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
        }
      });
    }
  }
}
