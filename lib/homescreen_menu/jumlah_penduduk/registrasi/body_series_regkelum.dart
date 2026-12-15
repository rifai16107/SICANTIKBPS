// ignore: file_names
import 'package:bps_cilacap/restAPI/repository_penduduk.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_umur_a.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_umur_b.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_umur_c.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_umur_d.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_umur_e.dart';
import 'package:flutter/material.dart';

class BodySeriesRegistrasiKelum extends StatefulWidget {
  const BodySeriesRegistrasiKelum({super.key});

  @override
  State<BodySeriesRegistrasiKelum> createState() =>
      _BodySeriesRegistrasiKelumState();
}

class _BodySeriesRegistrasiKelumState extends State<BodySeriesRegistrasiKelum> {
  final RepositoryJumlahPenduduk repositoryJumlahPenduduk =
      RepositoryJumlahPenduduk();
  late Future<dynamic> _futurePenduduk;
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    PendudukRegUmurE(),
    PendudukRegUmurD(),
    PendudukRegUmurC(),
    PendudukRegUmurB(),
    PendudukRegUmurA(),
  ];

  @override
  void initState() {
    super.initState();
    _futurePenduduk = repositoryJumlahPenduduk.getData();
  }

  String _safeYearAt(List items, int index, String fallback) {
    if (index >= 0 && index < items.length) {
      return items[index].tahun.toString();
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _futurePenduduk,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final List isijumlahpenduduk = snapshot.data as List;

          final List<String> years = [
            _safeYearAt(isijumlahpenduduk, 0, 'Tahun 1'),
            _safeYearAt(isijumlahpenduduk, 4, 'Tahun 2'),
            _safeYearAt(isijumlahpenduduk, 8, 'Tahun 3'),
            _safeYearAt(isijumlahpenduduk, 12, 'Tahun 4'),
            _safeYearAt(isijumlahpenduduk, 16, 'Tahun 5'),
          ];

          return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              elevation: 0,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Tahun',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedIndex,
                        dropdownColor: Colors.grey[900],
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Colors.orange,
                        ),
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        items: List.generate(years.length, (index) {
                          return DropdownMenuItem<int>(
                            value: index,
                            child: Text(years[index]),
                          );
                        }),
                        onChanged: (int? newIndex) {
                          if (newIndex != null) {
                            setState(() {
                              _selectedIndex = newIndex;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            body: _pages[_selectedIndex],
          );
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text('error', style: TextStyle(color: Colors.white)),
          );
        }

        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
    );
  }
}
