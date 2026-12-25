import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_apm_apk_kabkot.dart';
import 'package:flutter/material.dart';

class SeriesApmApkKabkot extends StatefulWidget {
  const SeriesApmApkKabkot({super.key});

  @override
  State<SeriesApmApkKabkot> createState() => _SeriesApmApkKabkot();
}

class _SeriesApmApkKabkot extends State<SeriesApmApkKabkot> {
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width-
        MediaQuery.of(context).padding.left -
        MediaQuery.of(context).padding.right;    
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "INDIKATOR PENDIDIKAN",
          style: TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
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
                  'Angka Partisipasi Murni (APM) dan Angka Partisipasi Kasar (APK) SD, SMP dan SMA di Kabupaten/Kota di Jawa Tengah',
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
            height: screenHeight * 0.85,
            width: screenWidth * 1,
            child: Column(
              children: const [
                Flexible(
                  fit: FlexFit.tight,
                  flex: 24,
                  child: BodySeriesApmApKabkot(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
