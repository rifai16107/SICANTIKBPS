import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/perumahan/perumahan_kabkot/kabkot_rumahbahanbakar/body_bahanbakar_kabkot.dart';
import 'package:flutter/material.dart';

class SeriesRumahbahanbakarKabkot extends StatefulWidget {
  const SeriesRumahbahanbakarKabkot({super.key});

  @override
  State<SeriesRumahbahanbakarKabkot> createState() =>
      _SeriesRumahbahanbakarKabkot();
}

class _SeriesRumahbahanbakarKabkot extends State<SeriesRumahbahanbakarKabkot> {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "INDIKATOR PERUMAHAN",
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(
            child: Icon(
              BackIcons.circle_arrow,
              size: 40,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(2),
        children: [
          Container(
            height: 80,
            color: Colors.white,
            child: Column(
              children: const [
                Text(
                  'Persentase Rumah Tangga Menurut Bahan Bakar Utama yang Digunakan untuk Memasak di Provinsi Jawa Tengah',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),

                Text(
                  'geser untuk melihat baris/kolom/bagian tabel lainnya',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.transparent,
            height: screenHeight * 0.82,
            width: screenWidth * 1,
            child: Column(
              children: const [
                Flexible(
                  fit: FlexFit.tight,
                  flex: 24,
                  child: BodyRumahkabkotBahanbakar(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
