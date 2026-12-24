import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_kabkot/pdrb_trw_kabkot/pdrb_adhk/body_trwadhk_kabkot.dart';
import 'package:flutter/material.dart';

class SeriesTrwadhkKabkot extends StatefulWidget {
  const SeriesTrwadhkKabkot({super.key});

  @override
  State<SeriesTrwadhkKabkot> createState() =>
      _SeriesTrwadhkKabkot();
}

class _SeriesTrwadhkKabkot extends State<SeriesTrwadhkKabkot> {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "PDRB TRIWULANAN KAB/KOTA",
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
            height: 70,
            color: Colors.white,
            child: Column(
              children: const [
                Text(
                  ' PDRB Triwulanan ADHK Menurut\n Kabupaten/Kota di Jawa Tengah (Milyar Rupiah)',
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
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.transparent,
            height: screenHeight * 0.83,
            width: screenWidth * 1,
            child: Column(
              children: const [
                Flexible(
                  fit: FlexFit.tight,
                  flex: 12,
                  child: BodyTrwadhkKabkot(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
