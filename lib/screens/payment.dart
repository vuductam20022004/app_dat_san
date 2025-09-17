
import 'package:flutter/material.dart';
import 'package:app_dat_san_master/providers/BookingProvider.dart';
import 'package:app_dat_san_master/models/Booking.dart';
import 'package:app_dat_san_master/models/BookingDetail.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:app_dat_san_master/providers/dat_lich_provider.dart';


class PaymentScreen extends StatefulWidget {

  final int idSan;
  final int idUser;
  final DateTime selectedDate;
  final Set<Offset> selectedSlots;
  final List<String> courts;
  final List<String> timeSlots;
  final double totalCost;
  final String nameSan;
  final String diaChi;
  final String phone;


  const PaymentScreen({Key? key,
    required this.idSan,
    required this.idUser,
    required this.selectedDate,
    required this.selectedSlots,
    required this.courts,
    required this.timeSlots,
    required this.totalCost,
    required this.nameSan,
    required this.diaChi,
    required this.phone,

  }) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String? selectedPayment;

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán'),
        leading: const BackButton(),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // THÔNG TIN ĐẶT LỊCH
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:  [
                    Text("Thông tin đặt lịch", style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),

                    Text.rich(TextSpan(children: [
                      TextSpan(text: "Tên sân: ", style: TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: widget.nameSan ?? '' ),
                    ])),

                    Text.rich(TextSpan(children: [
                      TextSpan(text: "Địa chỉ: ", style: TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: widget.diaChi ?? ''),
                    ])),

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
            ),

            const SizedBox(height: 16),

            // PHƯƠNG THỨC THANH TOÁN
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              child: Column(
                children: [
                  const ListTile(
                    title: Text("Phương thức thanh toán",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  RadioListTile<String>(
                    value: "bank",
                    onChanged: null,
                    groupValue: selectedPayment,
                    // onChanged: (value) => setState(() => selectedPayment = value),
                    title: const Text("Chuyển khoản ngân hàng"),
                    secondary: const Icon(Icons.account_balance),
                  ),
                  RadioListTile<String>(
                    value: "momo",
                    groupValue: selectedPayment,
                    onChanged: null,
                    // onChanged: (value) => setState(() => selectedPayment = value),
                    title: const Text("Thanh toán MOMO"),
                    secondary: const Icon(Icons.qr_code),
                  ),
                  RadioListTile<String>(
                    value: "later",
                    groupValue: selectedPayment,
                    onChanged: (value) => setState(() => selectedPayment = value),
                    title: const Text("Thanh toán trả sau"),
                    secondary: const Icon(Icons.account_balance_wallet_outlined),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // NÚT XÁC NHẬN
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: selectedPayment != null
                    ? () async  {

                  final bookingProvider = Provider.of<BookingProvider>(context, listen: false);

                  // Convert selectedSlots thành List<BookingDetail>
                  final List<BookingDetail> bookingDetails = widget.selectedSlots.map((slot) {
                    final courtId = widget.courts[slot.dx.toInt()];
                    final startTimeStr = widget.timeSlots[slot.dy.toInt()];
                    final startTime = DateTime.parse("2000-01-01 $startTimeStr:00");
                    final endTime = startTime.add(Duration(minutes: 30));
                    final endTimeStr = "${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}";

                    return BookingDetail(
                      fieldId: courtId,
                      timeStart: startTimeStr,
                      timeEnd: endTimeStr,
                      price: (widget.totalCost / widget.selectedSlots.length).round(),
                    );
                  }).toList();


                  final bookingData = Booking(
                    userId: widget.idUser,
                    clubId: widget.idSan,
                    bookingDate: widget.selectedDate.toIso8601String().split("T")[0],
                    totalHour: (widget.selectedSlots.length * 30 / 60).round(),
                    totalPrice: widget.totalCost.toInt(),
                    paymentMethod: selectedPayment!.toUpperCase(), // BANK, MOMO, LATER
                    details: bookingDetails,
                  );

                  final success = await bookingProvider.bookField(bookingData);
                  print(jsonEncode(bookingData.toJson()));

                  if (success) {
                    showLoadingAndSuccess(context);
                  } else {
                    // SnackBar cho thất bại
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Đặt sân thất bại. Vui lòng thử lại."),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }


                }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
                child: const Text(
                  "Xác nhận đặt",
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

void showLoadingAndSuccess(BuildContext context) async {
  // Hiển thị loading trước
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => Center(
      child: CircularProgressIndicator(),
    ),
  );

  // Giả lập thời gian xử lý đặt sân
  await Future.delayed(Duration(seconds: 2));

  // Đóng loading
  Navigator.of(context).pop();

  // Hiển thị dialog thành công với dấu tích
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.check_circle, color: Colors.green, size: 60),
          SizedBox(height: 16),
          Text(
            "Đặt sân thành công!",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    ),
  );

  // Tự động tắt sau 2 giây
  await Future.delayed(Duration(seconds: 2));
  // Chuyển đến trang chủ và xóa hết stack
  Provider.of<DatLichProvider>(context, listen: false).clearSlots();
  Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
}




