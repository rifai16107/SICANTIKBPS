// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/lajuyy_pengel_adhk/lajuadhkyy_pengel_trw_a.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/lajuyy_pengel_adhk/lajuadhkyy_pengel_trw_b.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/lajuyy_pengel_adhk/lajuadhkyy_pengel_trw_c.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositoryLajuadhkPengelTrw {
  final _baseURL = 'https://bps-3301-asap.my.id/api/pdrb-trw-pengel-laju';

  Future<List<ModelLajuadhkPengelTrw>?> getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final list = decoded['data'] as List? ?? const [];
        return list
            .map(
              (isipdrb) => ModelLajuadhkPengelTrw.fromJson(
                isipdrb as Map<String, dynamic>,
              ),
            )
            .toList();
      }
    } catch (isipdrb) {
      // ignore: avoid_print
      print(isipdrb.toString());
    }
    return null;
  }
}

class ModelLajuadhkPengelTrw {
  final int id;
  final String komponen;
  final String tahun;

  ModelLajuadhkPengelTrw({
    required this.id,
    required this.komponen,
    required this.tahun,
  });

  factory ModelLajuadhkPengelTrw.fromJson(Map<String, dynamic> json) {
    return ModelLajuadhkPengelTrw(
      id: int.tryParse(json['id'].toString()) ?? 0,
      komponen: json['komponen']?.toString() ?? '',
      tahun: json['tahun']?.toString() ?? '',
    );
  }
}

class BodyLajuadhkyyPengelTrw extends StatefulWidget {
  const BodyLajuadhkyyPengelTrw({super.key});

  @override
  State<BodyLajuadhkyyPengelTrw> createState() =>
      _BodyLajuadhkyyPengelTrwState();
}

class _BodyLajuadhkyyPengelTrwState extends State<BodyLajuadhkyyPengelTrw> {
  final RepositoryLajuadhkPengelTrw repositoryLajuadhkPengelTrw =
      RepositoryLajuadhkPengelTrw();
  late final Future<List<ModelLajuadhkPengelTrw>?> _futureData;

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryLajuadhkPengelTrw.getData();
  }

  String _yearMinusTwo(String raw, {String suffix = ''}) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return raw;
    return '${parsed - 2}$suffix';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ModelLajuadhkPengelTrw>?>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        final isipdrb = snapshot.data!;
        if (isipdrb.isEmpty) {
          return const Center(child: Text('Data kosong'));
        }

        final thn1 = _yearMinusTwo(isipdrb[0].tahun);
        final thn2 = isipdrb.length > 7
            ? _yearMinusTwo(isipdrb[7].tahun, suffix: '*')
            : thn1;
        final thn3 = isipdrb.length > 14
            ? _yearMinusTwo(isipdrb[14].tahun, suffix: '**')
            : thn2;

        // Latest year first, matching the reference dropdown ordering.
        final labels = [thn3, thn2, thn1];
        final pages = <Widget>[
          const LajuadhkyyPengelTrwC(),
          const LajuadhkyyPengelTrwB(),
          const LajuadhkyyPengelTrwA(),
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