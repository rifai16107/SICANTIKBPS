import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/hasil_skd/hasil_skd_kabkottahunan/skd_kabkottahunan_a.dart';
import 'package:bps_cilacap/homescreen_menu/hasil_skd/hasil_skd_kabkottahunan/skd_kabkottahunan_b.dart';
import 'package:bps_cilacap/homescreen_menu/hasil_skd/hasil_skd_kabkottahunan/skd_kabkottahunan_c.dart';
import 'package:bps_cilacap/homescreen_menu/hasil_skd/hasil_skd_kabkottahunan/skd_kabkottahunan_d.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositorySkdTahunan {
  final _baseURL = 'https://bps-3301-asap.my.id/api/skd-hasil-tahunan';

  Future<List<ModelSkdTahunan>> getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        var cokk = jsonDecode(response.body);
        return (cokk['data'] as List)
            .map((isiskdtahunan) => ModelSkdTahunan.fromJson(isiskdtahunan))
            .toList();
      }
    } catch (isiskdtahunan) {
      // ignore: avoid_print
      print(isiskdtahunan.toString());
    }
    return <ModelSkdTahunan>[];
  }
}

// ignore_for_file: non_constant_identifier_names
class ModelSkdTahunan {
  final int id;
  final String wilayah;
  final String tahun;

  ModelSkdTahunan({
    required this.id,
    required this.wilayah,
    required this.tahun,
  });

  factory ModelSkdTahunan.fromJson(Map<String, dynamic> json) {
    return ModelSkdTahunan(
      id: json['id'],
      wilayah: json['wilayah']?.toString() ?? '',
      tahun: json['tahun']?.toString() ?? '',
    );
  }
}

class BodySkdKabkotTahunan extends StatefulWidget {
  const BodySkdKabkotTahunan({super.key});

  @override
  State<BodySkdKabkotTahunan> createState() => _BodySkdKabkotTahunanState();
}

class _BodySkdKabkotTahunanState extends State<BodySkdKabkotTahunan> {
  final RepositorySkdTahunan repositoryskdtahunan = RepositorySkdTahunan();
  late Future<List<ModelSkdTahunan>> _futureData;

  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    SkdkabkotTahunanA(),
    SkdkabkotTahunanB(),
    SkdkabkotTahunanC(),
    SkdkabkotTahunanD(),
  ];

  @override
  void initState() {
    super.initState();
    _futureData = repositoryskdtahunan.getData();
  }

  List<String> _extractYears(String rawTahun) {
    if (rawTahun.length >= 19) {
      return [
        rawTahun.substring(0, 4),
        rawTahun.substring(5, 9),
        rawTahun.substring(10, 14),
        rawTahun.substring(15, 19),
      ];
    }
    final parts = rawTahun
        .split(RegExp(r'[^0-9]+'))
        .where((e) => e.isNotEmpty)
        .toList();
    return List.generate(
      4,
      (i) => i < parts.length ? parts[i] : 'Tahun ${i + 1}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ModelSkdTahunan>>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }

        final isiskdtahunan = snapshot.data ?? const <ModelSkdTahunan>[];
        if (isiskdtahunan.isEmpty) {
          return const Center(child: Text('Data tidak tersedia'));
        }

        final String rawTahun = isiskdtahunan.first.tahun;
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