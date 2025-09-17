



import 'package:flutter/material.dart';
import 'package:app_dat_san_master/providers/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/providers/history_booked_user_provider.dart';

class BookingHistoryScreen extends StatefulWidget {
  @override
  _BookingHistoryScreenState createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {

  bool _isLoading = true;
  List<dynamic> dataHistoryBooked = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }
  Future<void> _loadData() async {
    final userProvider = context.read<UserProvider>();
    final historyProvider = context.read<HistoryBookedUserProvider>();

    await userProvider.fetchProfileUsers();
    final user = userProvider.profileUser;
    print("3");

    if (user != null) {
      await historyProvider.fetchBooked(user.id);
      final data = historyProvider.featuredBooked;

      if (data != null) {
        setState(() {
          _isLoading = false;
          dataHistoryBooked = data;
          print(dataHistoryBooked);
        }


        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text("Lịch sử đặt sân")),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text("Lịch sử đặt sân"),
          backgroundColor: Colors.teal,
          elevation: 0,
          actions: [IconButton(icon: Icon(Icons.search), onPressed: () {})],
        ),
        body: Column(
          children: [
            // Tách TabBar ra riêng để có nền trắng
            Container(
              color: Colors.white,
              child: TabBar(
                labelColor: Colors.teal,
                unselectedLabelColor: Colors.black,
                indicatorColor: Colors.teal,
                tabs: const [
                  Tab(icon: Icon(Icons.map), text: "LS Đặt"),
                  Tab(icon: Icon(Icons.event), text: "Sự kiện"),
                  Tab(icon: Icon(Icons.group), text: "Giao hữu"),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  BookingList(bookings: dataHistoryBooked),
                  Center(child: Text("Sự kiện")),
                  Center(child: Text("Giao hữu")),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BookingList extends StatelessWidget {
  final List<dynamic> bookings;

  const BookingList({Key? key, required this.bookings}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.all(10),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        return BookingCard(
          nameSan: booking['nameSan'] ?? 'Không rõ tên sân',
          dateBooking: booking['booking_date'] ?? '',
          details: booking['field_id'] ?? '',
          address: booking['diaChi'] ?? 'Không rõ địa chỉ',
          // status: booking['status'] , // nullable
          timeStart: booking['time_start'],
          timeEnd: booking['time_end'],
        );
      },
    );
  }
}


class BookingCard extends StatelessWidget {
  final String nameSan;
  final String dateBooking;
  final String details;
  final String address;
  final String timeStart;
  final String timeEnd;

  BookingCard({
    required this.nameSan,
    required this.dateBooking,
    required this.details,
    required this.address,
    required this.timeStart,
    required this.timeEnd,

  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nameSan,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            SizedBox(height: 4),
            Text("Ngày: ${dateBooking}", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
            SizedBox(height: 4),
            Text("$details | $timeStart : $timeEnd"),
            SizedBox(height: 4),
            Text("Địa chỉ: ${address}", style: TextStyle(fontSize: 12, color: Colors.grey)),
            // if (status != null)
            //   Align(
            //     alignment: Alignment.centerRight,
            //     child: Text(
            //       status!,
            //       style: TextStyle(fontSize: 12, color: status == "Đã hủy" ? Colors.red : Colors.green),
            //     ),
            //   ),
          ],
        ),
      ),
    );
  }
}
