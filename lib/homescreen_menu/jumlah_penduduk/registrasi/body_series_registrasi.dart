// ignore: file_names
import 'package:bps_cilacap/restAPI/repository_penduduk_kecamatan.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_kecamatan_a.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_kecamatan_b.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_kecamatan_c.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_kecamatan_d.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/registrasi/pendudukreg_kecamatan_e.dart';
import 'package:flutter/material.dart';

class BodySeriesRegistrasi extends StatefulWidget {
  const BodySeriesRegistrasi({super.key});

  @override
  State<BodySeriesRegistrasi> createState() => _BodySeriesRegistrasiState();
}

class _BodySeriesRegistrasiState extends State<BodySeriesRegistrasi> {
  final RepositoryJumlahPendudukKecamatan repositoryJumlahPendudukKecamatan =
      RepositoryJumlahPendudukKecamatan();
  late Future<dynamic> _futurePenduduk;
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    PendudukRegKecamatanE(),
    PendudukRegKecamatanD(),
    PendudukRegKecamatanC(),
    PendudukRegKecamatanB(),
    PendudukRegKecamatanA(),
  ];

  @override
  void initState() {
    super.initState();
    _futurePenduduk = repositoryJumlahPendudukKecamatan.getData();
  }

  String _safeTahunFieldAt(List items, int index, String fallback) {
    if (index >= 0 && index < items.length) {
      final val = items[index].tahun?.toString().trim() ?? '';
      if (val.isNotEmpty) return val;
    }
    return fallback;
  }

  String _substringTahun123At(
    List items,
    int index, {
    required int start,
    required int end,
    required String fallback,
  }) {
    if (index >= 0 && index < items.length) {
      final raw = items[index].tahun_123?.toString().trim() ?? '';
      if (raw.isNotEmpty) {
        final safeStart = start.clamp(0, raw.length);
        final safeEnd = end.clamp(safeStart, raw.length);
        final sliced = raw.substring(safeStart, safeEnd).trim();
        if (sliced.isNotEmpty) return sliced;
      }
    }
    return fallback;
  }

  List<String> _buildYears(List items) {
    // Adjust start/end indices if your tahun_123 string uses a different offset
    return [
      _safeTahunFieldAt(items, 0, 'Tahun 1'), // Tahun 5 from `tahun` column
      _substringTahun123At(items, 0, start: 15, end: 19, fallback: 'Tahun 2'),
      _substringTahun123At(items, 0, start: 10, end: 14, fallback: 'Tahun 3'),
      _substringTahun123At(items, 0, start: 5, end: 9, fallback: 'Tahun 4'),
      _substringTahun123At(items, 0, start: 0, end: 4, fallback: 'Tahun 5'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _futurePenduduk,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final List isijumlahpenduduk = snapshot.data as List;
          final List<String> years = _buildYears(isijumlahpenduduk);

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
