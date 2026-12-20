import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/pengangguran_kabkot_a.dart';
import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/pengangguran_kabkot_b.dart';
import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/pengangguran_kabkot_c.dart';
import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/pengangguran_kabkot_d.dart';
import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/pengangguran_kabkot_e.dart';
import 'package:bps_cilacap/restAPI/repository_pengangguran_kabkot.dart';
import 'package:flutter/material.dart';

class BodySeriesPengangguranKabkot extends StatefulWidget {
  const BodySeriesPengangguranKabkot({super.key});

  @override
  State<BodySeriesPengangguranKabkot> createState() =>
      _BodySeriesPengangguranKabkotState();
}

class _BodySeriesPengangguranKabkotState
    extends State<BodySeriesPengangguranKabkot> {
  final RepositoryPengangguranKabkot penganggurankabkot =
      RepositoryPengangguranKabkot();
  late Future<List<dynamic>> _futureData;

  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    PengangguranKabkotE(),
    PengangguranKabkotD(),
    PengangguranKabkotC(),
    PengangguranKabkotB(),
    PengangguranKabkotA(),
  ];

  @override
  void initState() {
    super.initState();
    _futureData = penganggurankabkot.getData().then(
      (value) => value is List ? List<dynamic>.from(value) : <dynamic>[],
    );
  }

  List<String> _extractYears(String rawTahun) {
    if (rawTahun.length >= 24) {
      return [
        rawTahun.substring(20, 24),
        rawTahun.substring(15, 19),
        rawTahun.substring(10, 14),
        rawTahun.substring(5, 9),
        rawTahun.substring(0, 4),
      ];
    }
    final parts = rawTahun
        .split(RegExp(r'[^0-9]+'))
        .where((e) => e.isNotEmpty)
        .toList();
    return List.generate(
      5,
      (i) => i < parts.length ? parts[i] : 'Tahun ${i + 1}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }

        final isipenganggurankabkot = snapshot.data ?? const <dynamic>[];
        if (isipenganggurankabkot.isEmpty) {
          return const Center(child: Text('Data tidak tersedia'));
        }

        final String rawTahun =
            (isipenganggurankabkot.first.tahun ?? '').toString();
        final years = _extractYears(rawTahun);
        final int safeIndex = _selectedIndex.clamp(0, _pages.length - 1);

        return Scaffold(
          backgroundColor: const Color(0xFFF6F2F6),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                color: Colors.black,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Pilih Tahun:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 92,
                        minHeight: 38,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F1F1F),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFFFA000),
                          width: 1.5,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: safeIndex,
                          isDense: true,
                          isExpanded: false,
                          dropdownColor: const Color(0xFF1F1F1F),
                          icon: const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.arrow_drop_down,
                              color: Color(0xFFFFA000),
                              size: 20,
                            ),
                          ),
                          style: const TextStyle(
                            color: Color(0xFFFFA000),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                          items: List.generate(years.length, (index) {
                            return DropdownMenuItem<int>(
                              value: index,
                              child: Text(years[index]),
                            );
                          }),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedIndex = value;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                    ),
                    child: Container(
                      color: Colors.white,
                      child: IndexedStack(
                        index: safeIndex,
                        children: _pages,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}