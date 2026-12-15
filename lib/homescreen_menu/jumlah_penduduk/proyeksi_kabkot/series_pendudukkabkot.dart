import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi_kabkot/body_series_pendudukkabkot.dart';
import 'package:flutter/material.dart';

class SeriesPddkKabkot extends StatefulWidget {
  const SeriesPddkKabkot({super.key});

  @override
  State<SeriesPddkKabkot> createState() => _SeriesPddkKabkot();
}

class _SeriesPddkKabkot extends State<SeriesPddkKabkot> {
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "PENDUDUK KABUPATEN/KOTA",
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
        ),
        actions: [
          IconButton(
            onPressed: () {
              showModalBottomSheet(
                backgroundColor: Colors.white,
                context: context,
                builder: (context) {
                  return ListView(
                    children: [
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            alignment: Alignment.centerLeft,
                            child: const Text(
                              "Proyeksi Penduduk",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(5),
                            alignment: Alignment.centerLeft,
                            child: const Column(
                              children: [
                                Text(
                                  "   Proyeksi Penduduk merupakan suatu metode untuk memperkirakan/memproyeksikan jumlah penduduk berdasarkan hasil Sensus Penduduk dan/atau Hasil Survei Penduduk Antar Sensus (SUPAS). Data proyeksi digunakan untuk memenuhi ketersedian data penduduk ketika tidak ada sensus yang dilakukan pada tahun tersebut.",
                                  textAlign: TextAlign.justify,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(5),
                            alignment: Alignment.centerLeft,
                            child: const Column(
                              children: [
                                Text(
                                  "   Proyeksi penduduk biasanya dihitung untuk 10 tahun ke depan, sampai data penduduk hasil Sensus Penduduk berikutnya telah tersedia.",
                                ),
                              ],
                            ),
                          ),
                          const Divider(),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
            icon: const Icon(Icons.info_outlined),
          ),
        ],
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
                    'Penduduk Jawa Tengah Menurut Kabupaten/Kota',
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
            const Expanded(child: BodySeriesPddkKabkot()),
          ],
        ),
      ),
    );
  }
}
