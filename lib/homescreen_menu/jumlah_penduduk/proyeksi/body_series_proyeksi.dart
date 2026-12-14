import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_a.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_b.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_c.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_d.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_kecamatan_e.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ignore_for_file: non_constant_identifier_names
class Data {
  final int id;
  final String kecamatan;
  final String lk;
  final String pr;
  final String tahun;
  final String tahun_123;

  Data({
    required this.id,
    required this.kecamatan,
    required this.lk,
    required this.pr,
    required this.tahun,
    required this.tahun_123,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      kecamatan: json['kecamatan'].toString(),
      lk: json['lk'].toString(),
      pr: json['pr'].toString(),
      tahun: json['tahun'].toString(),
      tahun_123: (json['tahun_123'] ?? '').toString(),
    );
  }
}

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/penduduk-kecamatan');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    var cokk = jsonDecode(response.body);
    return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
  } else {
    throw Exception('Unexpected error occured!');
  }
}

class BodySeriesProyeksi extends StatefulWidget {
  const BodySeriesProyeksi({super.key});

  @override
  State<BodySeriesProyeksi> createState() => _BodySeriesProyeksiState();
}

class _BodySeriesProyeksiState extends State<BodySeriesProyeksi> {
  late Future<List<Data>> _futureData;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Data>>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        final List<Data> isijumlahpenduduk = snapshot.data!;
        if (isijumlahpenduduk.isEmpty) {
          return const Center(child: Text('Data tidak tersedia'));
        }

        final Data item = isijumlahpenduduk[0];

        // Combine item.tahun with sliced years from item.tahun_123
        final List<String> years;
        if (item.tahun_123.length >= 19) {
          final String thn5 = item.tahun;
          final String thn1 = item.tahun_123.substring(0, 4);
          final String thn2 = item.tahun_123.substring(5, 9);
          final String thn3 = item.tahun_123.substring(10, 14);
          final String thn4 = item.tahun_123.substring(15, 19);
          years = [thn5, thn4, thn3, thn2, thn1];
        } else {
          // Fallback if tahun_123 is empty or shorter than 19 chars
          years = isijumlahpenduduk.map((d) => d.tahun).toSet().toList()
            ..sort((a, b) => b.compareTo(a));
        }

        final List<Widget> pages = [
          const JumlahPendudukKecamatanE(),
          const JumlahPendudukKecamatanD(),
          const JumlahPendudukKecamatanC(),
          const JumlahPendudukKecamatanB(),
          const JumlahPendudukKecamatanA(),
        ];

        final int safeIndex = _selectedIndex.clamp(0, pages.length - 1);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.black,
            automaticallyImplyLeading: false,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Tahun:',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: DropdownButton<int>(
                    value: safeIndex,
                    dropdownColor: Colors.grey[900],
                    underline: const SizedBox(),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: Colors.orange,
                    ),
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    items: List.generate(years.length, (i) {
                      return DropdownMenuItem<int>(
                        value: i,
                        child: Text(years[i]),
                      );
                    }),
                    onChanged: (int? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _selectedIndex = newValue;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          body: pages[safeIndex],
        );
      },
    );
  }
}