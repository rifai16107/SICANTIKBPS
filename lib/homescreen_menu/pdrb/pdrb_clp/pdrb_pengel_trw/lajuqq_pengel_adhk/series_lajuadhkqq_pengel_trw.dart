import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/lajuqq_pengel_adhk/body_lajuadhkqq_pengel_trw.dart';
import 'package:flutter/material.dart';

class SeriesLajuadhkqqPengelTrw extends StatefulWidget {
  const SeriesLajuadhkqqPengelTrw({super.key});

  @override
  State<SeriesLajuadhkqqPengelTrw> createState() =>
      _SeriesLajuadhkqqPengelTrw();
}

class _SeriesLajuadhkqqPengelTrw extends State<SeriesLajuadhkqqPengelTrw> {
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
          "LAJU PDRB PENGELUARAN TRIWULANAN",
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
            height: 70,
            color: Colors.white,
            child: Column(
              children: const [
                Text(
                  ' Laju Pertumbuhan (q-to-q) PDRB Triwulanan Menurut Pengeluaran di Kabupaten Cilacap (Persen) ',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  'geser kolom berisi data ke kiri untuk melihat isian kolom lainnya',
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
                  child: BodyLajuadhkqqPengelTrw(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
