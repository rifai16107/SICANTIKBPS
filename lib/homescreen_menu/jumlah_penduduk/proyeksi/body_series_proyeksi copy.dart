import 'package:bps_cilacap/restAPI/repository_penduduk_kecamatan.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_a.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_b.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_c.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_d.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_e.dart';
import 'package:flutter/material.dart';

class BodySeriesProyeksi extends StatefulWidget {
  const BodySeriesProyeksi({super.key});

  @override
  State<BodySeriesProyeksi> createState() => _BodySeriesProyeksiState();
}

class _BodySeriesProyeksiState extends State<BodySeriesProyeksi> {
  final RepositoryJumlahPendudukKecamatan repositoryJumlahPenduduk =
      RepositoryJumlahPendudukKecamatan();

  late Future<dynamic> _futureData;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryJumlahPenduduk.getData();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        final List isijumlahpenduduk = snapshot.data as List;
        final item = isijumlahpenduduk[0];

        final String thn5 = item.tahun;
        final String thn1 = item.tahun_123.substring(0, 4);
        final String thn2 = item.tahun_123.substring(5, 9);
        final String thn3 = item.tahun_123.substring(10, 14);
        final String thn4 = item.tahun_123.substring(15, 19);

        final List<String> years = [thn5, thn4, thn3, thn2, thn1];
        final List<Widget> pages = [
          const JumlahPendudukKecamatanE(),
          const JumlahPendudukKecamatanD(),
          const JumlahPendudukKecamatanC(),
          const JumlahPendudukKecamatanB(),
          const JumlahPendudukKecamatanA(),
        ];

        // Guard against out-of-range index if data changes
        final int safeIndex = _selectedIndex.clamp(0, pages.length - 1);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.black,
            automaticallyImplyLeading: false,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Tahun:',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: DropdownButton<int>(
                    value: safeIndex,
                    dropdownColor: Colors.grey[900],
                    underline: const SizedBox(),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: Colors.orange,
                    ),
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    items: List.generate(years.length, (i) {
                      return DropdownMenuItem<int>(
                        value: i,
                        child: Text(years[i]),
                      );
                    }),
                    onChanged: (int? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _selectedIndex = newValue;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          body: pages[safeIndex],
        );
      },
    );
  }
}