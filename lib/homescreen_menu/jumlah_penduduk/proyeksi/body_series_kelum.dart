// ignore: file_names
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_umur_a.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_umur_b.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_umur_c.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_umur_d.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/penduduk_umur_e.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Data {
  final int id;
  final String gender;
  final String tahun;

  Data({required this.id, required this.gender, required this.tahun});

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      gender: json['gender'].toString(),
      tahun: json['tahun'].toString(),
    );
  }
}

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/penduduk');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    var cokk = jsonDecode(response.body);
    return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
  } else {
    throw Exception('Unexpected error occured!');
  }
}

class BodySeriesProyeksiKelum extends StatefulWidget {
  const BodySeriesProyeksiKelum({super.key});

  @override
  State<BodySeriesProyeksiKelum> createState() =>
      _BodySeriesProyeksiKelumState();
}

class _BodySeriesProyeksiKelumState extends State<BodySeriesProyeksiKelum> {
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
        if (item.tahun.length >= 19) {
          final String thn5 = item.tahun[1];
          final String thn4 = item.tahun[5];
          final String thn3 = item.tahun[9];
          final String thn2 = item.tahun[10];
          final String thn1 = item.tahun[15];
          years = [thn5, thn4, thn3, thn2, thn1];
        } else {
          // Fallback if tahun_123 is empty or shorter than 19 chars
          years = isijumlahpenduduk.map((d) => d.tahun).toSet().toList()
            ..sort((a, b) => b.compareTo(a));
        }

        final List<Widget> pages = [
          const JumlahPendudukUmurE(),
          const JumlahPendudukUmurD(),
          const JumlahPendudukUmurC(),
          const JumlahPendudukUmurB(),
          const JumlahPendudukUmurA(),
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
