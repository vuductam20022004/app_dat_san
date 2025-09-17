

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/providers/dat_lich_provider.dart';
import 'package:app_dat_san_master/providers/price_provider.dart';
import 'package:app_dat_san_master/screens/booking_information.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:app_dat_san_master/constants/constant_app.dart';

class DatLichScreen extends StatefulWidget {
  final dynamic id;
  final String nameSan;
  final String diaChi;
  const DatLichScreen({Key? key, required this.id ,required this.nameSan, required this.diaChi}) : super(key: key);

  @override
  DatLichScreenState createState() => DatLichScreenState();
}

class DatLichScreenState extends State<DatLichScreen> {
  List<String> courts = [];
  Map<String, Map<String, int>> priceMap = {};
  Set<Offset> bookedSlots = {};

  final List<String> timeSlots = List.generate(37, (index) {
    final hour = 5 + index ~/ 2;
    final minute = index % 2 == 0 ? '00' : '30';
    return '${hour.toString().padLeft(2, '0')}:$minute';
  });

  DateTime selectedDate = DateTime.now();
  List<List<int>> slotStatus = List.generate(8, (_) => List.generate(37, (_) => 0));

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await context.read<PriceProvider>().fetchPrice(widget.id);
      var fetchPrice = context.read<PriceProvider>().featuredPrices;
      print(fetchPrice);

      setState(() {
        for (var item in fetchPrice) {
          String field = item['nameField'];
          String timeRange = item['timeRange'];
          int price = (item['price'] ?? 0).toInt();

          priceMap.putIfAbsent(field, () => {});
          priceMap[field]![timeRange] = price;
        }
        courts = fetchPrice.map<String>((e) => e['nameField'] ?? '').toSet().toList();
      });
      await _fetchBookedSlots();
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      await _fetchBookedSlots(); // gọi lại khi đổi ngày
    }


  }

  double getPricePerSlot(int row, int col) {
    if (courts.isEmpty || priceMap.isEmpty) return 0;

    String field = courts[row];
    String time = timeSlots[col];
    int hour = int.tryParse(time.split(':')[0]) ?? 0;

    String range = '';
    if (hour >= 5 && hour < 12) {
      range = '05:00-12:00';
    } else if (hour >= 12 && hour < 18) {
      range = '12:00-18:00';
    } else if (hour >= 18 && hour <= 23) {
      range = '18:00-23:00';
    }
    else {
      return 0;
    }

    int? price = priceMap[field]?[range];
    return price?.toDouble() ?? 0;
  }

  Color getSlotColor(int row, int col, int status, Set<Offset> selectedSlots) {
    Offset slot = Offset(row.toDouble(), col.toDouble());

    if (selectedSlots.contains(slot)) return Colors.blueAccent;
    if (bookedSlots.contains(slot)) return Colors.red;

    String time = timeSlots[col];
    if (isPastTimeSlot(selectedDate, time)) return Colors.grey;
    return Colors.white;


  }

  @override
  Widget build(BuildContext context) {
    if (courts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Đặt lịch')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Đặt lịch'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<DatLichProvider>(
        builder: (context, datLichProvider, _) {
          final selectedSlots = datLichProvider.selectedSlots;
          int totalMinutes = selectedSlots.length * 30;
          double totalCost = selectedSlots.fold(
            0,
                (sum, slot) => sum + getPricePerSlot(slot.dx.toInt(), slot.dy.toInt()),
          );

          return Column(
            children: [
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegend(Colors.white, 'Trống'),
                  _buildLegend(Colors.red, 'Đã đặt'),
                  _buildLegend(Colors.grey, 'Tạm đóng'),
                  _buildLegend(Colors.blueAccent, 'Đã chọn'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: () => _selectDate(context),
                  ),
                  const SizedBox(width: 4),
                  Text(DateFormat('dd-MM-yyyy').format(selectedDate)),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      headingRowHeight: 40,
                      dataRowMinHeight: 40,
                      dataRowMaxHeight: 40,
                      columns: [
                        const DataColumn(label: Text('')),
                        ...timeSlots.map((time) => DataColumn(label: Text(time))).toList(),
                      ],
                      rows: List.generate(courts.length, (i) {
                        return DataRow(cells: [
                          DataCell(Text(courts[i])),
                          ...List.generate(timeSlots.length, (j) {
                            return DataCell(
                              GestureDetector(
                                onTap: () {
                                  // datLichProvider.toggleSlot(i, j);
                                  Offset slot = Offset(i.toDouble(), j.toDouble());
                                  String time = timeSlots[j];
                                  if (bookedSlots.contains(slot) || isPastTimeSlot(selectedDate, time)) return; // chặn nếu đã đặt
                                  datLichProvider.toggleSlot(i, j);

                                },
                                child: Container(
                                  width: 40,
                                  height: 30,
                                  color: getSlotColor(i, j, slotStatus[i][j], selectedSlots),
                                ),
                              ),
                            );
                          }),
                        ]);
                      }),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Thời gian: ${totalMinutes ~/ 60}h${totalMinutes % 60}"),
                    const SizedBox(height: 4),
                    Text(
                      "Tổng tiền: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(totalCost)}",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 20, left: 16, right: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: selectedSlots.isNotEmpty
                        ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => BookingInfoScreen(
                          selectedDate: selectedDate,
                          selectedSlots: selectedSlots,
                          courts: courts,
                          timeSlots: timeSlots,
                          totalCost: totalCost,
                          nameSan: widget.nameSan,
                          diaChi: widget.diaChi,
                          idSan: widget.id,
                        )),
                      );
                    }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: selectedSlots.isNotEmpty
                          ? Colors.teal
                          : Colors.grey.shade300,
                      foregroundColor: selectedSlots.isNotEmpty
                          ? Colors.white
                          : Colors.black54,
                    ),
                    child: const Text('Tiếp theo'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          color: color,
          margin: const EdgeInsets.symmetric(horizontal: 5),
        ),
        Text(label),
        const SizedBox(width: 10),
      ],
    );
  }

  Future<void> _fetchBookedSlots() async {
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final uri = Uri.parse('http://${AppConstant.baseUrl}:8080/api/bookings/booked-fields?clubId=${widget.id}');
    final response = await http.get(uri);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final newBooked = <Offset>{};

      for (var item in data) {
        if (item['booking_date'] == dateStr) {
          String fieldId = item['field_id'];
          String start = item['time_start'].substring(0, 5); // "18:00"
          String end = item['time_end'].substring(0, 5);     // "20:00"

          int row = courts.indexOf(fieldId);
          int startCol = timeSlots.indexOf(start);
          int endCol = timeSlots.indexOf(end);

          if (row != -1 && startCol != -1 && endCol != -1) {
            for (int col = startCol; col < endCol; col++) {
              newBooked.add(Offset(row.toDouble(), col.toDouble()));
            }
          }
        }
      }
      setState(() {
        bookedSlots = newBooked;
      });
    }
  }

  //hàm xử lí thời gian trong quá khứ không cho người dùng đặt
  bool isPastTimeSlot(DateTime date, String time) {
    final now = DateTime.now();

    final slotDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(time.split(':')[0]),
      int.parse(time.split(':')[1]),
    );

    return slotDateTime.isBefore(now);
  }

}

