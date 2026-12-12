import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const GiniKabkot());

class GiniKabkot extends StatefulWidget {
  const GiniKabkot({super.key});

  @override
  State<GiniKabkot> createState() => _GiniKabkotState();
}

class _GiniKabkotState extends State<GiniKabkot> {
  late Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  @override
  Widget build(BuildContext context) {
    //double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          toolbarHeight: 70,
          flexibleSpace: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text(
                      'Gini Rasio (Koefisien Gini Rasio) Kabupaten/Kota\n'
                      'Di Jawa Tengah',
                      style: TextStyle(
                        color: Color.fromARGB(255, 17, 17, 17),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'geser kolom berisi data ke kiri untuk melihat isian kolom lainnya',
                      style: TextStyle(
                        color: Color.fromARGB(255, 17, 17, 17),
                        fontWeight: FontWeight.normal,
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: FutureBuilder<List<Data>>(
            future: _futureData,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final items = snapshot.data ?? [];

              return Padding(
                padding: const EdgeInsets.all(0.0),
                child: AdaptiveTableLayout<Data>(
                  items: items,
                  isLoading:
                      snapshot.connectionState == ConnectionState.waiting,
                  // Memaksa tampilan tetap berbentuk tabel grid di layar HP
                  layoutMode: TableLayoutMode.table,
                  fillHeight: true,
                  showPagination: false, // Menampilkan semua 36 baris sekaligus
                  showSelection: false,
                  showSearch: false,
                  density: TableDensity.compact,

                  // Kustomisasi warna agar senada dengan warna oranye-krem sebelumnya
                  theme:
                      AdaptiveTableTheme.light(
                        context,
                        accentColor: const Color.fromARGB(255, 236, 152, 24),
                      ).copyWith(
                        headerBackgroundColor: const Color.fromARGB(
                          255,
                          236,
                          152,
                          24,
                        ),
                        headerTextStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                        alternateRowBackgroundColor: const Color.fromARGB(
                          51,
                          228,
                          200,
                          108,
                        ),
                        useAlternateRows: true,
                      ),

                  // Definisi Kolom
                  columns: [
                    AdaptiveTableColumn<Data>(
                      id: 'wilayah',
                      title:
                          'Kabupaten/Kota', // Tetap ditulis 1 baris di sini agar rapi saat diekspor ke Excel/PDF
                      width: screenWidth * 0.42,
                      pin: ColumnPin.start,
                      // 2. Gunakan headerBuilder untuk tampilan 2 baris di layar
                      headerBuilder: (context) => const Text(
                        'Kabupaten/Kota',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          //height: 1.2, // Mengatur jarak vertikal antar baris
                          color: Colors.white,
                        ),
                      ),
                      cellBuilder: (context, data) {
                        final isProvinsi = data.wilayah.toLowerCase().contains(
                          'jawa tengah',
                        );
                        return Text(
                          data.wilayah,
                          style: TextStyle(
                            fontWeight: isProvinsi
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 13,
                            color: const Color.fromARGB(255, 17, 17, 17),
                          ),
                        );
                      },
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'tahun_2023',
                      title: '2023',
                      width: screenWidth * 0.20,
                      alignment: TableColumnAlignment.center,
                      valueFormatter: (v) => Format.convertTo(v as double?, 3),
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'tahun_2024',
                      title: '2024',
                      width: screenWidth * 0.20,
                      alignment: TableColumnAlignment.center,
                      valueFormatter: (v) => Format.convertTo(v as double?, 3),
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'tahun_2025',
                      title: '2025',
                      width: screenWidth * 0.20,
                      alignment: TableColumnAlignment.end,
                      valueFormatter: (v) => Format.convertTo(v as double?, 3),
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'tahun_2026',
                      title: '2026',
                      width: screenWidth * 0.20,
                      alignment: TableColumnAlignment.end,
                      valueFormatter: (v) => Format.convertTo(v as double?, 3),
                    ),
                  ],

                  // Nilai data untuk sorting, pencarian, serta ekspor Excel & PDF
                  valueProviders: {
                    'wilayah': (d) => d.wilayah,
                    'tahun_2023': (d) => double.tryParse(d.gini2020),
                    'tahun_2024': (d) => double.tryParse(d.gini2021),
                    'tahun_2025': (d) => double.tryParse(d.gini2022),
                    'tahun_2026': (d) => double.tryParse(d.gini2023),
                  },

                  // Pengaturan Ekspor ke Excel dan PDF
                  showExport: true,
                  showPrint: false,
                  exportOptions: const TableExportOptions(
                    fileName: 'gini_rasio_jateng',
                    //formats: {ExportFormat.excel, ExportFormat.pdf},
                    includeTotals:
                        false, // Dimatikan karena baris terakhir sudah berisi angka "Jawa Tengah"
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/ketimpangan-gini');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    var cokk = jsonDecode(response.body);
    return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
  } else {
    throw Exception('Unexpected error occured!');
  }
}

// ignore_for_file: non_constant_identifier_names
class Data {
  final int id;
  final String wilayah;
  final String gini2020;
  final String gini2021;
  final String gini2022;
  final String gini2023;
  final String tahun;

  Data({
    required this.id,
    required this.wilayah,
    required this.gini2020,
    required this.gini2021,
    required this.gini2022,
    required this.gini2023,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      wilayah: json['wilayah'],
      gini2020: json['gini2020'],
      gini2021: json['gini2021'],
      gini2022: json['gini2022'],
      gini2023: json['gini2023'],
      tahun: json['tahun'],
    );
  }
}
