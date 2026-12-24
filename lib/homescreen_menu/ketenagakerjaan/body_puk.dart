// ignore: file_names
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_puk/isi_puk_a.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_puk/isi_puk_b.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_puk/isi_puk_c.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_puk/isi_puk_d.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_puk/isi_puk_e.dart';
import 'package:bps_cilacap/restAPI/repository_tenaga_kerja.dart';
import 'package:flutter/material.dart';

class BodyPuk extends StatefulWidget {
  const BodyPuk({super.key});

  @override
  State<BodyPuk> createState() => _BodyPukState();
}

class _BodyPukState extends State<BodyPuk> {
  final RepositoryTenagaKerja repositorytenagakerja = RepositoryTenagaKerja();
  late Future<dynamic> _futureData;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositorytenagakerja.getData();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<dynamic>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        final List isitenagakerja = snapshot.data as List;
        if (isitenagakerja.isEmpty) {
          return const Center(child: Text('Data tidak tersedia'));
        }

        final List<String> years;
        if (isitenagakerja.length >= 5 &&
            isitenagakerja[0].tahun.toString().length > 1 &&
            isitenagakerja[1].tahun.toString().length > 5 &&
            isitenagakerja[2].tahun.toString().length > 9 &&
            isitenagakerja[3].tahun.toString().length > 10 &&
            isitenagakerja[4].tahun.toString().length > 15) {
          final String thn5 = isitenagakerja[0].tahun[1].toString();
          final String thn4 = isitenagakerja[1].tahun[5].toString();
          final String thn3 = isitenagakerja[2].tahun[9].toString();
          final String thn2 = isitenagakerja[3].tahun[10].toString();
          final String thn1 = isitenagakerja[4].tahun[15].toString();
          years = [thn5, thn4, thn3, thn2, thn1];
        } else {
          years = isitenagakerja
              .map((d) => d.tahun.toString())
              .toSet()
              .toList();
        }

        final List<Widget> pages = [
          const IsiPukE(),
          const IsiPukD(),
          const IsiPukC(),
          const IsiPukB(),
          const IsiPukA(),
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