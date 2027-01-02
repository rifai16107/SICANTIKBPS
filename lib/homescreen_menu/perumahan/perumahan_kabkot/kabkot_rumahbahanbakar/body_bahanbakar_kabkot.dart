import 'dart:async';
import 'dart:convert';

import 'package:bps_cilacap/homescreen_menu/perumahan/perumahan_kabkot/kabkot_rumahbahanbakar/bahanbakar_kabkot_a.dart';
import 'package:bps_cilacap/homescreen_menu/perumahan/perumahan_kabkot/kabkot_rumahbahanbakar/bahanbakar_kabkot_b.dart';
import 'package:bps_cilacap/homescreen_menu/perumahan/perumahan_kabkot/kabkot_rumahbahanbakar/bahanbakar_kabkot_c.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositoryRumahkabkotBahanbakar {
  final _baseURL = 'https://bps-3301-asap.my.id/api/rumahkabkot-bahanbakar';

  Future getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        var cokk = jsonDecode(response.body);
        return (cokk['data'] as List)
            .map((isirumah) => ModelRumahkabkotBahanbakar.fromJson(isirumah))
            .toList();
      }
    } catch (isirumah) {
      // ignore: avoid_print
      print(isirumah.toString());
    }
  }
}

// ignore_for_file: non_constant_identifier_names
class ModelRumahkabkotBahanbakar {
  final int id;
  final String wilayah;
  final String tahun;

  ModelRumahkabkotBahanbakar({
    required this.id,
    required this.wilayah,
    required this.tahun,
  });

  factory ModelRumahkabkotBahanbakar.fromJson(Map<String, dynamic> json) {
    return ModelRumahkabkotBahanbakar(
      id: json['id'],
      wilayah: json['wilayah'],
      tahun: json['tahun'],
    );
  }
}

class BodyRumahkabkotBahanbakar extends StatefulWidget {
  const BodyRumahkabkotBahanbakar({super.key});

  @override
  State<BodyRumahkabkotBahanbakar> createState() =>
      _BodyRumahkabkotBahanbakarState();
}

class _BodyRumahkabkotBahanbakarState extends State<BodyRumahkabkotBahanbakar> {
  final RepositoryRumahkabkotBahanbakar _repositoryrumahkabkot =
      RepositoryRumahkabkotBahanbakar();
  late final Future<dynamic> _future = _repositoryrumahkabkot.getData();

  int _selectedIndex = 0;

  String _safeSub(String raw, int start, int end, String fallback) {
    if (raw.length >= end) return raw.substring(start, end);
    if (raw.length > start) return raw.substring(start);
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        final List isirumah = snapshot.data as List;
        final String rawTahun = isirumah.isNotEmpty
            ? isirumah[0].tahun.toString()
            : '';

        // Ordered newest-to-oldest to match the reference dropdown behavior
        final years = [
          _safeSub(rawTahun, 10, 14, 'Tahun 3'),
          _safeSub(rawTahun, 5, 9, 'Tahun 2'),
          _safeSub(rawTahun, 0, 4, 'Tahun 1'),
        ];

        final pages = <Widget>[
          const RumahkabkotBahanbakarC(),
          const RumahkabkotBahanbakarB(),
          const RumahkabkotBahanbakarA(),
        ];

        return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    const Text(
                      'Tahun',
                      style: TextStyle(
                        color: Color(0xFF212121),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 14),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedIndex,
                        dropdownColor: const Color(0xFFF9F4FA),
                        elevation: 4,
                        borderRadius: BorderRadius.circular(4),
                        iconEnabledColor: const Color(0xFF424242),
                        style: const TextStyle(
                          color: Color(0xFF212121),
                          fontWeight: FontWeight.w400,
                          fontSize: 13.5,
                        ),
                        selectedItemBuilder: (context) => List.generate(
                          years.length,
                          (i) => Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              years[i],
                              style: const TextStyle(
                                color: Color(0xFF212121),
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                        items: List.generate(years.length, (i) {
                          final isSelected = i == _selectedIndex;
                          return DropdownMenuItem<int>(
                            value: i,
                            child: Container(
                              width: 130,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              color: isSelected
                                  ? const Color(0xFFDCD6DE)
                                  : Colors.transparent,
                              child: Text(
                                years[i],
                                style: const TextStyle(
                                  color: Color(0xFF212121),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          );
                        }),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _selectedIndex = val);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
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