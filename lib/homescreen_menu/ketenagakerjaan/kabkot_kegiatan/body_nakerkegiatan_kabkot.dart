import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_kegiatan/nakerkegiatan_kabkot_a.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_kegiatan/nakerkegiatan_kabkot_b.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_kegiatan/nakerkegiatan_kabkot_c.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_kegiatan/nakerkegiatan_kabkot_d.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_kegiatan/nakerkegiatan_kabkot_e.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositoryNakerKabkotKegiatan {
  final _baseURL = 'https://bps-3301-asap.my.id/api/nakerkabkot-kegiatan';

  Future<List<ModelNakerKabkotKegiatan>> getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        var cokk = jsonDecode(response.body);
        return (cokk['data'] as List)
            .map((isinaker) => ModelNakerKabkotKegiatan.fromJson(isinaker))
            .toList();
      }
    } catch (isinaker) {
      // ignore: avoid_print
      print(isinaker.toString());
    }
    return [];
  }
}

// ignore_for_file: non_constant_identifier_names
class ModelNakerKabkotKegiatan {
  final int id;
  final String wilayah;
  final String bekerja_n1;
  final String penganggur_n1;
  final String bak_n1;
  final String tahun;

  ModelNakerKabkotKegiatan({
    required this.id,
    required this.wilayah,
    required this.bekerja_n1,
    required this.penganggur_n1,
    required this.bak_n1,
    required this.tahun,
  });

  factory ModelNakerKabkotKegiatan.fromJson(Map<String, dynamic> json) {
    return ModelNakerKabkotKegiatan(
      id: json['id'],
      wilayah: json['wilayah'].toString(),
      bekerja_n1: json['bekerja_n1'].toString(),
      penganggur_n1: json['penganggur_n1'].toString(),
      bak_n1: json['bak_n1'].toString(),
      tahun: json['tahun'].toString(),
    );
  }
}

class BodyNakerKabkotKegiatan extends StatefulWidget {
  const BodyNakerKabkotKegiatan({super.key});

  @override
  State<BodyNakerKabkotKegiatan> createState() =>
      _BodyNakerKabkotKegiatanState();
}

class _BodyNakerKabkotKegiatanState extends State<BodyNakerKabkotKegiatan> {
  final RepositoryNakerKabkotKegiatan repositoryNakerKabkot =
      RepositoryNakerKabkotKegiatan();
  late Future<List<ModelNakerKabkotKegiatan>> _futureData;

  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    NakerkabkotKegiatanE(),
    NakerkabkotKegiatanD(),
    NakerkabkotKegiatanC(),
    NakerkabkotKegiatanB(),
    NakerkabkotKegiatanA(),
  ];

  @override
  void initState() {
    super.initState();
    _futureData = repositoryNakerKabkot.getData();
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
    return FutureBuilder<List<ModelNakerKabkotKegiatan>>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }

        final isinaker = snapshot.data ?? [];
        if (isinaker.isEmpty) {
          return const Center(child: Text('Data tidak tersedia'));
        }

        final years = _extractYears(isinaker.first.tahun);
        final int safeIndex = _selectedIndex.clamp(0, _pages.length - 1);

        return Scaffold(
          backgroundColor: const Color(0xFFF6F2F6),
          body: Column(
            children: [
              // Black selector bar matching reference layout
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

              // Rounded white surface below the bar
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