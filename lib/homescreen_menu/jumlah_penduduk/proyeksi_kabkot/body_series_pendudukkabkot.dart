import 'package:bps_cilacap/restAPI/repository_penduduk_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi_kabkot/penduduk_kabkot_a.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi_kabkot/penduduk_kabkot_b.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi_kabkot/penduduk_kabkot_c.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi_kabkot/penduduk_kabkot_d.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi_kabkot/penduduk_kabkot_e.dart';
import 'package:flutter/material.dart';

class BodySeriesPddkKabkot extends StatefulWidget {
  const BodySeriesPddkKabkot({super.key});

  @override
  State<BodySeriesPddkKabkot> createState() => _BodySeriesPddkKabkotState();
}

class _BodySeriesPddkKabkotState extends State<BodySeriesPddkKabkot> {
  final RepositoryJumlahPendudukKabkot repositoryJumlahPenduduk =
      RepositoryJumlahPendudukKabkot();
  late Future<dynamic> _futurePenduduk;
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    JumlahPendudukKabkotE(),
    JumlahPendudukKabkotD(),
    JumlahPendudukKabkotC(),
    JumlahPendudukKabkotB(),
    JumlahPendudukKabkotA(),
  ];

  @override
  void initState() {
    super.initState();
    _futurePenduduk = repositoryJumlahPenduduk.getData();
  }

  String _substringTahunAt(
    List items,
    int index, {
    required int start,
    required int end,
    required String fallback,
  }) {
    if (index >= 0 && index < items.length) {
      final raw = items[index].tahun?.toString().trim() ?? '';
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
    return [
      _substringTahunAt(items, 0, start: 20, end: 24, fallback: 'Tahun 5'),
      _substringTahunAt(items, 0, start: 15, end: 19, fallback: 'Tahun 4'),
      _substringTahunAt(items, 0, start: 10, end: 14, fallback: 'Tahun 3'),
      _substringTahunAt(items, 0, start: 5, end: 9, fallback: 'Tahun 2'),
      _substringTahunAt(items, 0, start: 0, end: 4, fallback: 'Tahun 1'),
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
