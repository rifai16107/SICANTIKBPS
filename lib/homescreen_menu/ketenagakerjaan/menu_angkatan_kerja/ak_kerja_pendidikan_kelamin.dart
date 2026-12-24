import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_ak_pendidikan/isi_ak_pendidikan_a.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_ak_pendidikan/isi_ak_pendidikan_b.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_ak_pendidikan/isi_ak_pendidikan_c.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_ak_pendidikan/isi_ak_pendidikan_d.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/isi_ak_pendidikan/isi_ak_pendidikan_e.dart';
import 'package:bps_cilacap/restAPI/repository_penduduk_pendidikan.dart';
import 'package:flutter/material.dart';

class AKKerjaPendidikanKelamin extends StatefulWidget {
  const AKKerjaPendidikanKelamin({super.key});

  @override
  State<AKKerjaPendidikanKelamin> createState() =>
      _AKKerjaPendidikanKelaminState();
}

class _AKKerjaPendidikanKelaminState extends State<AKKerjaPendidikanKelamin> {
  final RepositoryPendudukPendidikan repositoryPendudukPendidikan =
      RepositoryPendudukPendidikan();
  late Future<dynamic> _futureData;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryPendudukPendidikan.getData();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'PENDUDUK BEKERJA (PENDIDIKAN)',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(2),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              constraints: BoxConstraints(minHeight: screenHeight * 0.075),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              color: Colors.black,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Persentase Penduduk yang Bekerja menurut Tingkat Pendidikan dan Jenis Kelamin di Kabupaten Cilacap',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 2),
                  Text(
                    'geser kolom berisi data untuk melihat isian baris/kolom lainnya',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.normal,
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<dynamic>(
                future: _futureData,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('error'));
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    );
                  }

                  final List isitenagakerja = snapshot.data as List;
                  if (isitenagakerja.length < 5) {
                    return const Center(
                      child: Text('Data kurang dari 5 baris'),
                    );
                  }

                  final String th1 = isitenagakerja[0].tahun.toString();
                  final String th2 = isitenagakerja[1].tahun.toString();
                  final String th3 = isitenagakerja[2].tahun.toString();
                  final String th4 = isitenagakerja[3].tahun.toString();
                  final String th5 = isitenagakerja[4].tahun.toString();

                  final List<String> years = [th1, th2, th3, th4, th5];
                  final List<Widget> pages = [
                    const IsiAkPendidikanE(),
                    const IsiAkPendidikanD(),
                    const IsiAkPendidikanC(),
                    const IsiAkPendidikanB(),
                    const IsiAkPendidikanA(),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}