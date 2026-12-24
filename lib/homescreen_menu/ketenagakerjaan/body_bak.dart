import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_bak/isi_bak_a.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_bak/isi_bak_b.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_bak/isi_bak_c.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_bak/isi_bak_d.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_body_bak/isi_bak_e.dart';
import 'package:bps_cilacap/restAPI/repository_bkn_angkatan_kerja.dart';
import 'package:flutter/material.dart';

class BodyBak extends StatefulWidget {
  const BodyBak({super.key});

  @override
  State<BodyBak> createState() => _BodyBakState();
}

class _BodyBakState extends State<BodyBak> {
  final RepositoryBknAngkatanKerja repositorybknangkatankerja =
      RepositoryBknAngkatanKerja();
  late Future<dynamic> _futureData;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositorybknangkatankerja.getData();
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

        final List<String> years = isitenagakerja.length >= 5
            ? [
                isitenagakerja[0].tahun.toString(),
                isitenagakerja[1].tahun.toString(),
                isitenagakerja[2].tahun.toString(),
                isitenagakerja[3].tahun.toString(),
                isitenagakerja[4].tahun.toString(),
              ]
            : isitenagakerja
                .map((d) => d.tahun.toString())
                .toSet()
                .toList();

        final List<Widget> pages = const [
          IsiBakE(),
          IsiBakD(),
          IsiBakC(),
          IsiBakB(),
          IsiBakA(),
        ];

        final int maxCount =
            years.length < pages.length ? years.length : pages.length;
        final int safeIndex = _selectedIndex.clamp(0, maxCount - 1);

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
                    items: List.generate(maxCount, (i) {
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