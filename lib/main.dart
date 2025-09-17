import 'package:app_dat_san_master/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'screens/order_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/information.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/providers/san_provider.dart';
import 'package:app_dat_san_master/providers/price_provider.dart';
import 'package:app_dat_san_master/screens/start_screen.dart';
import 'package:app_dat_san_master/providers/dat_lich_provider.dart';
import 'package:app_dat_san_master/providers/user_provider.dart';
import 'package:app_dat_san_master/providers/BookingProvider.dart';
import 'package:app_dat_san_master/providers/OrderedSlotProvider.dart';
import 'package:app_dat_san_master/providers/history_booked_user_provider.dart';
import 'package:app_dat_san_master/providers/RegisterProvider.dart';



void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SanProvider()),
        ChangeNotifierProvider(create: (_) => PriceProvider()),
        ChangeNotifierProvider(create: (_) => DatLichProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
        ChangeNotifierProvider(create: (_) => OrderedSlotProvider()),
        ChangeNotifierProvider(create: (_) => HistoryBookedUserProvider()),
        ChangeNotifierProvider(create: (_) => RegisterProvider()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  // final bool isLoggedIn = false; // Sau này dùng SharedPreferences hoặc Provider
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      // home:  isLoggedIn ? HomeScreen() : LoginScreen(),
      home:  SplashScreen(),

      routes: {
        '/home': (context) => HomeScreen(),
        '/login':(context) => LoginScreen()
      },

    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0; //


  /// Danh sách màn hình
  final List<Widget> _pages = [
    HomeScreen1(), //trang home
    BookingHistoryScreen(), //trang xem ls
    BookingScreen(), // Trang đặt sân
    Center(child: Text("Cộng đồng")),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],

      /// Thanh điều hướng
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.blue,
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "Lịch sử"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: "Đặt Sân"),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: "Cộng đồng"),
          BottomNavigationBarItem(icon: Icon(Icons.info), label: "Thông tin"),
        ],
      ) ,

    );
  }
}