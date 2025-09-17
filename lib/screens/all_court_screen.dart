


import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app_dat_san_master/providers/san_provider.dart';
import 'package:app_dat_san_master/widget/court_card.dart';

class AllCourtsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SanProvider>(context);
    final courts = provider.featuredCourts;
    final isLoading = provider.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text("Tất cả sân"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: courts.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: CourtCard(court: courts[index]),
          );
        },
      ),
    );
  }
}
