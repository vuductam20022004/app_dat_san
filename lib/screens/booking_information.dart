
import 'package:flutter/material.dart';
import 'package:app_dat_san_master/providers/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/models/user.dart';
import 'package:app_dat_san_master/screens/payment.dart';

class BookingInfoScreen extends StatefulWidget {

  final DateTime selectedDate;
  final Set<Offset> selectedSlots;
  final List<String> courts;
  final List<String> timeSlots;
  final double totalCost;
  final String nameSan;
  final String diaChi;
  final int idSan;

  const BookingInfoScreen({Key? key,
    required this.selectedDate,
    required this.selectedSlots,
    required this.courts,
    required this.timeSlots,
    required this.totalCost,
    required this.nameSan,
    required this.diaChi,
    required this.idSan
  }) : super(key: key);

  @override
  _BookingInfoScreenState createState() => _BookingInfoScreenState();
}

class _BookingInfoScreenState extends State<BookingInfoScreen> {
  late Set<Offset> selectedSlots;
  User? currentUser;
  bool _isLoading = true;

  @override
  void initState()   {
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
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },

        ),

        title: Text(
          "Thông tin đặt sân",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.teal,
      ),


      body: SafeArea(
        child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Thông tin sân
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Tên sân: ${widget.nameSan}",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Địa chỉ: ${widget.diaChi}",
                      style: TextStyle(color: Colors.blue),
                    ),
                    SizedBox(height: 8),
                    Text("Thời gian: ${widget.selectedDate.day.toString().padLeft(2, '0')}-${widget.selectedDate.month.toString().padLeft(2, '0')}-${widget.selectedDate.year}"),
                    ...widget.selectedSlots.map((slot) {
                      final courtName = widget.courts[slot.dx.toInt()];
                      final time = widget.timeSlots[slot.dy.toInt()];

                      // Parse chuỗi thời gian
                      final startTime = DateTime.parse("2000-01-01 ${time}:00");
                      final endTime = startTime.add(Duration(minutes: 30));
                      final timeFormatted = "${time} - ${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}";

                      return Text("- $courtName : $timeFormatted | 30 phút");
                    }).toList(),

                    SizedBox(height: 8),
                    Text("Tổng giờ: ${(widget.selectedSlots.length * 30) ~/ 60}h${(widget.selectedSlots.length * 30) % 60}"),
                    Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Tổng tiền:", style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          "${widget.totalCost.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')} đ",
                          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20),

              /// Thông tin người đặt
              Text(
                "Thông tin người đặt:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),

              TextField(
                controller: TextEditingController(text: currentUser!.fullName),
                decoration: InputDecoration(
                  hintText: "Nhập tên người đặt",
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 12),
              TextField(
                controller: TextEditingController(text: currentUser!.phone),
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: "Nhập số điện thoại",
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 12),
              TextField(
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: "Thêm ghi chú cho chủ sân",
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),


              /// Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (context) => PaymentScreen(
                          idSan: widget.idSan,
                          idUser: currentUser!.id,
                          selectedDate: widget.selectedDate ,
                          selectedSlots: widget.selectedSlots,
                          courts: widget.courts,
                          timeSlots: widget.timeSlots,
                          totalCost: widget.totalCost,
                          nameSan: widget.nameSan,
                          diaChi: widget.diaChi,
                          phone: currentUser!.phone,

                        )));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    "Xác nhận và thanh toán",
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        )
      ),
      backgroundColor: Colors.grey.shade100,

    );
  }
}
