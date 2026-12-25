// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_kabkot/pdrb_trw_kabkot/lajutrwqq_kabkot/trwlajuqq_kabkot_a.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_kabkot/pdrb_trw_kabkot/lajutrwqq_kabkot/trwlajuqq_kabkot_b.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_kabkot/pdrb_trw_kabkot/lajutrwqq_kabkot/trwlajuqq_kabkot_c.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositoryTrwlajuqqKabkot {
  final _baseURL = 'https://bps-3301-asap.my.id/api/trwlajuqq-kabkot';

  Future<List<ModelLajuTrwccKabkot>?> getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final list = decoded['data'] as List? ?? const [];
        return list
            .map(
              (isipdrbtrw) => ModelLajuTrwccKabkot.fromJson(
                isipdrbtrw as Map<String, dynamic>,
              ),
            )
            .toList();
      }
    } catch (isipdrbtrw) {
      // ignore: avoid_print
      print(isipdrbtrw.toString());
    }
    return null;
  }
}

class ModelLajuTrwccKabkot {
  final int id;
  final String wilayah;
  final String tahun;

  ModelLajuTrwccKabkot({
    required this.id,
    required this.wilayah,
    required this.tahun,
  });

  factory ModelLajuTrwccKabkot.fromJson(Map<String, dynamic> json) {
    return ModelLajuTrwccKabkot(
      id: int.tryParse(json['id'].toString()) ?? 0,
      wilayah: json['wilayah']?.toString() ?? '',
      tahun: json['tahun']?.toString() ?? '',
    );
  }
}

class BodyTrwlajuqqKabkot extends StatefulWidget {
  const BodyTrwlajuqqKabkot({super.key});

  @override
  State<BodyTrwlajuqqKabkot> createState() => _BodyTrwlajuqqKabkotState();
}

class _BodyTrwlajuqqKabkotState extends State<BodyTrwlajuqqKabkot> {
  final RepositoryTrwlajuqqKabkot repositoryrpdrbtrwkabkot =
      RepositoryTrwlajuqqKabkot();
  late final Future<List<ModelLajuTrwccKabkot>?> _futureData;

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryrpdrbtrwkabkot.getData();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ModelLajuTrwccKabkot>?>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        final isirumah = snapshot.data!;
        if (isirumah.isEmpty) {
          return const Center(child: Text('Data kosong'));
        }

        final rawTahun = isirumah[0].tahun;
        final thn1 = rawTahun.length >= 4 ? rawTahun.substring(0, 4) : rawTahun;
        final thn2 = rawTahun.length >= 9 ? '${rawTahun.substring(5, 9)} *' : thn1;
        final thn3 = rawTahun.length >= 14 ? '${rawTahun.substring(10, 14)} **' : thn2;

        // Latest year first, matching the reference dropdown ordering.
        final labels = [thn3, thn2, thn1];
        final pages = <Widget>[
          const TrwlajuqqKabkotC(),
          const TrwlajuqqKabkotB(),
          const TrwlajuqqKabkotA(),
        ];

        final safeIndex = _selectedIndex.clamp(0, pages.length - 1);

        return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
                ),
                child: Row(
                  children: [
                    const Text(
                      'Tahun: ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: safeIndex,
                      underline: const SizedBox.shrink(),
                      items: List.generate(
                        labels.length,
                        (i) => DropdownMenuItem<int>(
                          value: i,
                          child: Text(
                            labels[i],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedIndex = value);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: safeIndex,
                  children: pages,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}