import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_formalin/body_series_nakerformalin_kabkot.dart';
import 'package:flutter/material.dart';

class SeriesNakerkabkotFormalin extends StatefulWidget {
  const SeriesNakerkabkotFormalin({super.key});

  @override
  State<SeriesNakerkabkotFormalin> createState() =>
      _SeriesNakerkabkotFormalin();
}

class _SeriesNakerkabkotFormalin extends State<SeriesNakerkabkotFormalin> {
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;     
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "FORMAL DAN INFORMAL",
          style: TextStyle(fontSize: 16, color: Colors.white),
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
      body: Container(
        padding: const EdgeInsets.all(2),
        child: Column(
          children: [
            Container(
            width:screenWidth,
            height: 74,
            color: Colors.black,
            child: const Column(
              children: [
                Text(
                  'Rata-Rata Upah/Gaji Bersih per Bulan Pekerja Formal\n' 'dan Informal di Provinsi Jawa Tengah',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  'geser tabel/kolom untuk melihat kolom/baris lainnya',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.normal,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
            Flexible(
              child: SizedBox(
                height: screenHeight * 0.95,
                child: const BodySeriesNakerkabkotFormalin(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
