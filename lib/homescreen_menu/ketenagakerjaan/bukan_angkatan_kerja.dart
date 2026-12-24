import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/body_bak.dart';
import 'package:flutter/material.dart';

class BukanAngkatanKerja extends StatefulWidget {
  const BukanAngkatanKerja({super.key});

  @override
  State<BukanAngkatanKerja> createState() => _BukanAngkatanKerja();
}

class _BukanAngkatanKerja extends State<BukanAngkatanKerja> {
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    //final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "PENDUDUK USIA KERJA (15+ Tahun)",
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
      body: Padding(
        padding: const EdgeInsets.all(2),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              constraints: BoxConstraints(minHeight: screenHeight * 0.075),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              color: Colors.black,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [ 
                  Text(
                    "Jumlah Penduduk Usia Kerja (15+ tahun) Kabupaten Cilacap Menurut Kegiatan dan Jenis Kelamin",
                    style: TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 2),
                  Text(
                    'geser kolom berisi data untuk melihat isian baris/kolom lainnya',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.normal,
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ], 
                ),
              ),
            const Expanded(child: BodyBak()),
          ],
        ),
      ),
    );
  }
}
