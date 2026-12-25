import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_cilacap/sarped/body_sarped.dart';
import 'package:flutter/material.dart';

class SeriesSarped extends StatefulWidget {
  const SeriesSarped({super.key});

  @override
  State<SeriesSarped> createState() => _SeriesSarped();
}

class _SeriesSarped extends State<SeriesSarped> {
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
                  'Jumlah Sekolah, Guru dan Murid di Sekolah Negeri dan Swasta Menurut Tahun Ajaran di Kabupaten Cilacap',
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
                  child: BodySeriesSarped(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
