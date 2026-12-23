import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel/laju_pdrb_adhk/laju_pdrb_adhk_pengel.dart';
import 'package:flutter/material.dart';

class SeriesLajuPdrb extends StatefulWidget {
  const SeriesLajuPdrb({super.key});

  @override
  State<SeriesLajuPdrb> createState() => _SeriesLajuPdrb();
}

class _SeriesLajuPdrb extends State<SeriesLajuPdrb> {
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth =
        MediaQuery.of(context).size.width -
        MediaQuery.of(context).padding.left -
        MediaQuery.of(context).padding.right;    
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "LAJU PDRB ADHK",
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
            height: 78,
            color: Colors.white,
            child: Column(
              children: const [
                Text(
                  'Laju Pertumbuhan PDRB Kabupaten Cilacap ADHK (2010)\n Menurut Komponen Pengeluaran (persen)',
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
            height: screenHeight * 0.85,
            width: screenWidth,
            child: Column(
              children: const [
                Flexible(
                  fit: FlexFit.tight,
                  flex: 12,
                  child: LajuPdrbAdhkPengel(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
