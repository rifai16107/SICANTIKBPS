// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_lu_trw/lajuyy_lu_adhk/lajuadhkyy_lu_trw_a.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_lu_trw/lajuyy_lu_adhk/lajuadhkyy_lu_trw_b.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_lu_trw/lajuyy_lu_adhk/lajuadhkyy_lu_trw_c.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositoryLajuadhkLuTrw {
  final _baseURL = 'https://bps-3301-asap.my.id/api/pdrb-trw-lapu17-laju';

  Future<List<ModelLajuadhkLuTrw>?> getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        var cokk = jsonDecode(response.body);
        return (cokk['data'] as List)
            .map((isipdrb) => ModelLajuadhkLuTrw.fromJson(isipdrb))
            .toList();
      }
    } catch (isipdrb) {
      // ignore: avoid_print
      print(isipdrb.toString());
    }
    return null;
  }
}

class ModelLajuadhkLuTrw {
  final int id;
  final String sektor;
  final String tahun;

  ModelLajuadhkLuTrw({
    required this.id,
    required this.sektor,
    required this.tahun,
  });

  factory ModelLajuadhkLuTrw.fromJson(Map<String, dynamic> json) {
    return ModelLajuadhkLuTrw(
      id: int.tryParse(json['id'].toString()) ?? 0,
      sektor: json['sektor']?.toString() ?? '',
      tahun: json['tahun']?.toString() ?? '',
    );
  }
}

class BodyLajuadhkyyLuTrw extends StatefulWidget {
  const BodyLajuadhkyyLuTrw({super.key});

  @override
  State<BodyLajuadhkyyLuTrw> createState() => _BodyLajuadhkyyLuTrwState();
}

class _BodyLajuadhkyyLuTrwState extends State<BodyLajuadhkyyLuTrw> {
  final RepositoryLajuadhkLuTrw repositoryLajuadhkLuTrw =
      RepositoryLajuadhkLuTrw();
  late final Future<List<ModelLajuadhkLuTrw>?> _futureData;

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryLajuadhkLuTrw.getData();
  }

  String _yearMinusTwo(String raw, {String suffix = ''}) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) return raw;
    return '${parsed - 2}$suffix';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ModelLajuadhkLuTrw>?>(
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
        final thn2 = isipdrb.length > 18
            ? _yearMinusTwo(isipdrb[18].tahun, suffix: '*')
            : thn1;
        final thn3 = isipdrb.length > 36
            ? _yearMinusTwo(isipdrb[36].tahun, suffix: '**')
            : thn2;

        final labels = [thn3, thn2, thn1];
        final pages = <Widget>[
          const LajuadhkyyLuTrwC(),
          const LajuadhkyyLuTrwB(),
          const LajuadhkyyLuTrwA(),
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