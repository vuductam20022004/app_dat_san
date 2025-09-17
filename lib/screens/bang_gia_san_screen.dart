

import 'package:flutter/material.dart';
import 'package:app_dat_san_master/providers/price_provider.dart';
import 'package:provider/provider.dart';


class BangGiaSanScreen extends StatefulWidget {
  final dynamic id;

  const BangGiaSanScreen({Key? key, required this.id}) : super(key: key);
  @override
  _BangGiaSanScreenState createState() => _BangGiaSanScreenState();
}

class _BangGiaSanScreenState extends State<BangGiaSanScreen>{
  List<List<String>> dataA1A4 = [];
  // gọi API lấy giá của sân theo ID của sân hiện tại
  @override
  void initState() {
    super.initState();
    // Gọi fetchCourts chỉ 1 lần
    Future.microtask(
            () async {
          //goi API
          await context.read<PriceProvider>().fetchPrice(widget.id);
          //lấy dl ở provider
          var fetchPrice = context.read<PriceProvider>().featuredPrices;
          print(fetchPrice);

          // Chuyển fetchPrice (list map) thành list list string
          setState(() {
            dataA1A4 = fetchPrice.map<List<String>>((item) {
              return [
                item['nameField'] ?? '',
                item['timeRange'] ?? '',
                (item['price']?.toString() ?? '') + ' đ', // hoặc format giá đẹp hơn
                (item['price']?.toString() ?? '') + ' đ',
              ];
            }).toList();
          });
        }
    );
  }
  Widget buildTitle(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      color: Colors.blue[700],
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget buildTable(List<List<String>> rows) {
    return DataTable(
      columnSpacing: 20,
      columns: const [
        DataColumn(label: Text('Sân')),
        DataColumn(label: Text('Khung giờ')),
        DataColumn(label: Text('Cố định')),
        DataColumn(label: Text('Tự chọn')),
      ],
      rows: rows
          .map(
            (r) => DataRow(
          cells: r.map((c) {
            final isPrice = c.contains('.');
            return DataCell(
              Text(
                c,
                style: TextStyle(
                  color: isPrice ? Colors.red : Colors.black,
                  fontWeight: isPrice ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            );
          }).toList(),
        ),
      )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // final dataA1A4 = [
    //   ['A1', '05:00-12:00', '120.000', '120.000'],
    //   ['A2', '12:00-18:00', '100.000', '100.000'],
    //   ['A3', '18:00-23:00', '150.000', '150.000'],
    //   ['A4', '18:00-23:00', '150.000', '150.000'],
    //   ['V1', '18:00-23:00', '150.000', '150.000'],
    //   ['V2', '18:00-23:00', '150.000', '150.000'],
    //   ['V3', '18:00-23:00', '150.000', '150.000'],
    //   ['V4', '18:00-23:00', '150.000', '150.000'],
    // ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bảng giá sân'),
        leading: const BackButton(),
        backgroundColor: Colors.teal,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            buildTitle('Danh sách giá các sân'),
            buildTable(dataA1A4),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
