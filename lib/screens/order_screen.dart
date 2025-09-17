import 'package:app_dat_san_master/home/home.dart';
import 'package:flutter/material.dart';
import 'package:app_dat_san_master/screens/detail_screen.dart';
import 'package:app_dat_san_master/providers/san_provider.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/main.dart';

class BookingScreen extends StatefulWidget {
  @override
  _BookingScreenState createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  // final List<Map<String, dynamic>> courts = [
  //   {
  //     "image": "assets/images/court1.jpg",
  //     "name": "Sân Pickleball Mái Che",
  //     "address": "129 Trương Định, Hai Bà Trưng...",
  //     "distance": "565 m",
  //   },
  // ];
  TextEditingController _searchController = TextEditingController();
  String searchText = '';
  @override
  void initState() {
    super.initState();
    // Gọi fetchCourts chỉ 1 lần
    Future.microtask(() => context.read<SanProvider>().fetchCourts());
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SanProvider>(context);
    // final isLoading = provider.isLoading;
    final allCourts = provider.featuredCourts;
    final courts = allCourts.where((court) {
      final name = (court['nameSan'] ?? '').toString().toLowerCase();
      return name.contains(searchText);
    }).toList();


    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            /// Thanh tìm kiếm
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => HomeScreen()),
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.arrow_back, color: Colors.black),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: TextField(
                        // xử lí tìm kiếm real time trên giao diện
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            searchText = value.toLowerCase().trim();
                          });
                        },
                        decoration: InputDecoration(
                          hintText: "Tìm kiếm",
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          suffixIcon: Icon(Icons.tune, color: Colors.grey),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),


            /// Danh sách sân theo dạng lưới
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.builder(
                  physics: BouncingScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, // Hiển thị 2 cột
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: courts.length,
                  itemBuilder: (context, index) {
                    return CourtCard(court: courts[index]);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget hiển thị thông tin từng sân
class CourtCard extends StatelessWidget {
  final Map<String, dynamic> court;
  CourtCard({required this.court});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CourtDetailScreen(court: court),
          ),
        );
      },
      child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// Hình ảnh sân
          ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            child: Stack(
              children: [
                // Image.asset(
                //   "assets/images/background.jpg",
                //   width: double.infinity,
                //   height: 80,
                //   fit: BoxFit.cover,
                // ),
                Image.network(
                  court["images"], //URL
                  width: double.infinity,
                  height: 80,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(child: Icon(Icons.error));
                  },
                ),

                /// Khoảng cách (Góc trên phải)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[800],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      "500m",
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// Thông tin sân
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  court["nameSan"],
                  style:
                  TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  court["diaChi"],
                  style:
                  TextStyle(fontSize: 12, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                /// Xếp hạng (5 sao)
                Row(
                  children: List.generate(5, (index) {
                    return Icon(Icons.star, color: Colors.orange, size: 14);
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}
