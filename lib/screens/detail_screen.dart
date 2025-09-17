

import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:app_dat_san_master/screens/order_detail_screen.dart';
import 'package:app_dat_san_master/screens/bang_gia_san_screen.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/providers/price_provider.dart';

class CourtDetailScreen extends StatefulWidget {
  final Map<String, dynamic> court;
  // CourtDetailScreen({required this.court});

  const CourtDetailScreen({Key? key, required this.court}) : super(key: key);
  @override
  _CourtDetailScreenState createState() => _CourtDetailScreenState();
}
 class _CourtDetailScreenState extends State<CourtDetailScreen>{


   final List<String> imageUrls = [
     "https://media.istockphoto.com/id/2135898462/vi/anh/s%C3%A2n-tennis-c%E1%BB%A7a-c%C3%A2u-l%E1%BA%A1c-b%E1%BB%99-th%E1%BB%83-thao.jpg?s=2048x2048&w=is&k=20&c=YV4C3nr_cn6n0ZqyjBwpLrQswhf5Nqse2bgyMEjyys0=",
     "https://media.istockphoto.com/id/860602112/vi/anh/s%C3%A2n-tennis-trong-c%C3%B4ng-vi%C3%AAn-c%E1%BB%99ng-%C4%91%E1%BB%93ng.jpg?s=2048x2048&w=is&k=20&c=aIukuGco5dK_5lnF7-ifiDgDvITuQ9MxSYNrP4X4b70=",
     "https://media.istockphoto.com/id/1361951787/vi/anh/s%C3%A2n-b%C3%B3ng-ng%C3%A2m.jpg?s=2048x2048&w=is&k=20&c=6S2PCVP5iQuQ4t6drVw1MHvacPHuPKmoDp7P2ZlypW4=",
     "https://media.istockphoto.com/id/1413647952/vi/anh/s%C3%A2n-b%C3%B3ng-d%C6%B0a-chua-trong-c%C3%B4ng-vi%C3%AAn-c%C3%B4ng-c%E1%BB%99ng.jpg?s=2048x2048&w=is&k=20&c=oE0m58vnCPY5AYhjKRqo1UhttM0XzOm-FKIePHO8hQQ=",
   ];
   @override
   Widget build(BuildContext context) {
     print(widget.court);
     return Scaffold(
       body: SingleChildScrollView(

         child: Column(
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             // Hình ảnh sân
             Stack(
               children: [
                 Image.network(
                   widget.court["images"], // URL
                   width: double.infinity,
                   height: 250,
                   fit: BoxFit.cover,
                 ),
                 Positioned(
                   top: 40,
                   left: 16,
                   child: CircleAvatar(
                     backgroundColor: Colors.black45,
                     child: IconButton(
                       icon: Icon(Icons.arrow_back, color: Colors.white),
                       onPressed: () {
                         Navigator.pop(context);
                       },
                     ),
                   ),
                 ),
               ],
             ),
             Padding(
               padding: const EdgeInsets.all(16.0),
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   // Tên sân và đánh giá
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       Text(
                         // "Sunrise Pickleball Club",
                         widget.court['nameSan'] ?? 'Ten San',

                         style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                       ),
                       ElevatedButton(
                         onPressed: () {
                           Navigator.push(
                             context,
                             MaterialPageRoute(
                               builder: (_) => BangGiaSanScreen(id: widget.court['id']),
                             ),
                           );
                         },
                         style: ElevatedButton.styleFrom(
                           backgroundColor: Colors.amber,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                         ),
                         child: Text("Bảng giá"),
                       ),
                     ],
                   ),
                   SizedBox(height: 5),
                   Row(
                     children: [
                       RatingBarIndicator(
                         rating: 4.5,
                         itemBuilder: (context, index) => Icon(Icons.star, color: Colors.amber),
                         itemCount: 5,
                         itemSize: 20.0,
                       ),
                       SizedBox(width: 5),
                       Text("(12 lượt đánh giá)", style: TextStyle(color: Colors.grey)),
                     ],
                   ),
                   SizedBox(height: 10),
                   Row(
                     children: [
                       Icon(Icons.location_on, color: Colors.green),
                       SizedBox(width: 5),
                       Expanded(
                         child: Text(
                           // "Ngõ 210, đường 208, tổ 1, thị trấn An Dương, Hải Phòng",
                           widget.court["diaChi"] ?? 'Địa chỉ:',
                           style: TextStyle(color: Colors.blue, fontSize: 16),
                         ),
                       ),
                     ],
                   ),
                   SizedBox(height: 10),
                   Text(
                       "Giờ mở cửa: ${widget.court["gioMoCua"] ?? ''}",
                       style: TextStyle(fontWeight: FontWeight.bold)),
                   SizedBox(height: 10),
                   RichText(
                     text: TextSpan(
                       style: TextStyle(color: Colors.blue, fontSize: 12),
                       children: [
                         ..._buildTextWithPhoneUnderline(widget.court["chiThich"] ?? ''),
                       ],
                     ),
                   ),
                   SizedBox(height: 10),
                   Divider(),

                   // Tiện ích
                   Text("Tiện ích", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                   SizedBox(height: 10),
                   Wrap(
                     spacing: 16,
                     runSpacing: 8,
                     children: [
                       _buildFacilityItem("Chỗ để ôtô"),
                       _buildFacilityItem("Hướng dẫn viên"),
                       _buildFacilityItem("Cho thuê vợt, bóng"),
                       _buildFacilityItem("Đồ ăn nhẹ"),
                       _buildFacilityItem("Thuê giày, quần áo"),
                       _buildFacilityItem("Sân trong nhà"),
                       _buildFacilityItem("Massage"),
                     ],
                   ),
                   SizedBox(height: 10),

                   Text("Hình ảnh", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                   SingleChildScrollView(
                     scrollDirection: Axis.horizontal,
                     child: Row(
                       children: imageUrls.map((url) {
                         return GestureDetector(
                           onTap: () {
                             Navigator.push(
                               context,
                               MaterialPageRoute(
                                 builder: (_) => ImagePreviewScreen(imageUrl: url),
                               ),
                             );
                           },
                           child: Hero(
                           tag: url,
                           child: Padding(
                             padding: const EdgeInsets.symmetric(horizontal: 10),
                             child: Image.network(url, width: 250),
                           ),
                         ),
                         );
                       }).toList(),
                     ),
                   ),


                   SizedBox(height: 10),
                   Divider(),

                   // Đánh giá
                   Text("Đánh giá", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                   SizedBox(height: 10),
                   ListTile(
                     leading: CircleAvatar(backgroundImage: NetworkImage("https://example.com/user1.jpg")),
                     title: Text("Lan Huong", style: TextStyle(fontWeight: FontWeight.bold)),
                     subtitle: Text("ok la"),
                     trailing: RatingBarIndicator(
                       rating: 5,
                       itemBuilder: (context, index) => Icon(Icons.star, color: Colors.amber),
                       itemCount: 5,
                       itemSize: 20.0,
                     ),
                   ),
                   SizedBox(height: 10),
                 ],
               ),
             ),
           ],
         ),
       ),
       bottomNavigationBar: Padding(
         padding: const EdgeInsets.all(16.0),
         child: ElevatedButton(
           onPressed: () {
             Navigator.push(context,
                 MaterialPageRoute(builder: (context) => DatLichScreen(
                   id: widget.court["id"],
                   nameSan: widget.court['nameSan'],
                  diaChi: widget.court['diaChi'],
                 )));
           },
           style: ElevatedButton.styleFrom(
             backgroundColor: Colors.teal,
             minimumSize: Size(double.infinity, 50),
             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
           ),
           child: Text("Đặt sân ngay", style: TextStyle(fontSize: 18, color: Colors.white)),
         ),
       ),
     );
   }

   Widget _buildFacilityItem(String text) {
     return Row(
       mainAxisSize: MainAxisSize.min,
       children: [
         Icon(Icons.check_circle, color: Colors.green, size: 20),
         SizedBox(width: 5),
         Text(text),
       ],
     );
   }
 }

//  Class Hiển thị ảnh toàn màn hình.
class ImagePreviewScreen extends StatelessWidget {
  final String imageUrl;

  const ImagePreviewScreen({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Center(
        child:Hero(
          tag: imageUrl,
          child: InteractiveViewer( // Cho phép zoom và kéo
          child: Image.network(imageUrl),
          ),
        ),
      )
    );
  }
}

// hàm để phân tích số điện thoại có trong String để underline
List<TextSpan> _buildTextWithPhoneUnderline(String text) {
  final regex = RegExp(r'(\d{9,11})'); // Số điện thoại từ 9 đến 11 số
  final spans = <TextSpan>[];

  int start = 0;

  for (final match in regex.allMatches(text)) {
    if (match.start > start) {
      spans.add(TextSpan(text: text.substring(start, match.start)));
    }

    spans.add(TextSpan(
      text: match.group(0),
      style: TextStyle(
        decoration: TextDecoration.underline,
        fontWeight: FontWeight.bold,
      ),
    ));

    start = match.end;
  }

  if (start < text.length) {
    spans.add(TextSpan(text: text.substring(start)));
  }

  return spans;
}

