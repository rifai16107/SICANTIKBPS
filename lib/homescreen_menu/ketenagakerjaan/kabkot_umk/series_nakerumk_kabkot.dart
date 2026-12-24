import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_umk/body_nakerumk_kabkot.dart';
import 'package:flutter/material.dart';
class SeriesNakerUmkkabkot extends StatefulWidget {
  const SeriesNakerUmkkabkot({super.key});

  @override
  State<SeriesNakerUmkkabkot> createState() => _SeriesNakerUmkkabkot();
}

class _SeriesNakerUmkkabkot extends State<SeriesNakerUmkkabkot> {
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
          "UMK Kab/Kota di Jawa Tengah",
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
      body: ListView(
        padding: const EdgeInsets.all(2),
        children: [
          Container(
            height: 74,
            color: Colors.black,
            child: const Column(
              children: [
                Text(
                  'Upah Minimum Kabupaten/Kota (UMK)\n' 'di Provinsi Jawa Tengah',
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
          Container(
            color: Colors.transparent,
            height: screenHeight,
            width: screenWidth,
            child: const Column(
              children: [
                Flexible(
                  fit: FlexFit.tight,
                  flex: 24,
                  child: BodyNakerumkKabkot(),
                ),
              ],
            ),
          ),
        ],
      ),
      
    );
  }
}
