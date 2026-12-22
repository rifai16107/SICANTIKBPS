import 'package:bps_cilacap/homescreen_menu/inflasi/isi_inflasi_series/series_inflasi_a.dart';
import 'package:bps_cilacap/homescreen_menu/inflasi/isi_inflasi_series/series_inflasi_b.dart';
import 'package:bps_cilacap/homescreen_menu/inflasi/isi_inflasi_series/series_inflasi_c.dart';
import 'package:bps_cilacap/restAPI/repository_series_inflasi.dart';
import 'package:flutter/material.dart';

class BodySeriesInflasi extends StatefulWidget {
  const BodySeriesInflasi({super.key});

  @override
  State<BodySeriesInflasi> createState() => _BodySeriesInflasiState();
}

class _BodySeriesInflasiState extends State<BodySeriesInflasi> {
  final RepositorySeriesInflasi repositoryseriesinflasi =
      RepositorySeriesInflasi();
  late Future<List<dynamic>> _futureData;

  int _selectedIndex = 0;

  // Urutan disamakan dengan _extractYears: [index 24] -> [index 12] -> [index 0]
  final List<Widget> _pages = const [
    SeriesInflasiC(),
    SeriesInflasiB(),
    SeriesInflasiA(),
  ];

  @override
  void initState() {
    super.initState();
    _futureData = repositoryseriesinflasi.getData().then(
      (value) => value is List ? List<dynamic>.from(value) : <dynamic>[],
    );
  }

  String _readField(dynamic item, String key) {
    if (item == null) return '';
    if (item is Map) {
      return (item[key] ?? '').toString().trim();
    }
    try {
      final d = item as dynamic;
      switch (key) {
        case 'tahun':
          return (d.tahun ?? '').toString().trim();
        default:
          return '';
      }
    } catch (_) {
      return '';
    }
  }

  String _formatYear(List<dynamic> items, int idx, String fallback) {
    if (idx < 0 || idx >= items.length) return fallback;
    final tahun = _readField(items[idx], 'tahun');
    return tahun.isNotEmpty ? tahun : fallback;
  }

  List<String> _extractYears(List<dynamic> isiSeriesInflasi) {
    return [
      _formatYear(isiSeriesInflasi, 24, 'Tahun 1'),
      _formatYear(isiSeriesInflasi, 12, 'Tahun 2'),
      _formatYear(isiSeriesInflasi, 0, 'Tahun 3'),
    ];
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

        final isiSeriesInflasi = snapshot.data ?? const <dynamic>[];
        if (isiSeriesInflasi.isEmpty) {
          return const Center(child: Text('Data tidak tersedia'));
        }

        final years = _extractYears(isiSeriesInflasi);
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
                        minWidth: 120,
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
                      child: IndexedStack(index: safeIndex, children: _pages),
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
