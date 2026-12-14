import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const JumlahPendudukKecamatanC());

class JumlahPendudukKecamatanC extends StatefulWidget {
  const JumlahPendudukKecamatanC({super.key});

  @override
  State<JumlahPendudukKecamatanC> createState() =>
      _JumlahPendudukKecamatanCState();
}

class _JumlahPendudukKecamatanCState extends State<JumlahPendudukKecamatanC> {
  late Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  /// Bold only for exact "Cilacap" (excludes Cilacap Selatan, Tengah, Utara).
  bool _isCilacapBoldRow(Data data) {
    return data.kecamatan.trim().toLowerCase() == 'kab. cilacap';
  }

  double _parseDouble(String value) => double.tryParse(value.toString()) ?? 0.0;

  Widget _centeredHeader(String title, {double leftPadding = 0}) {
    return Padding(
      padding: EdgeInsets.only(left: leftPadding),
      child: Center(
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: FutureBuilder<List<Data>>(
            future: _futureData,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final items = snapshot.data ?? [];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AdaptiveTableLayout<Data>(
                      items: items,
                      isLoading:
                          snapshot.connectionState == ConnectionState.waiting,
                      // Memaksa tampilan tetap berbentuk tabel grid di layar HP
                      layoutMode: TableLayoutMode.table,
                      fillHeight: true,
                      showPagination: false,
                      showSelection: false,
                      showSearch: false,
                      density: TableDensity.compact,

                      theme:
                          AdaptiveTableTheme.light(
                            context,
                            accentColor: const Color(0xFF0D47A1), // Dark Blue
                          ).copyWith(
                            headerBackgroundColor: const Color(
                              0xFF0D47A1,
                            ), // Dark Blue
                            headerTextStyle: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.white,
                            ),
                            rowBackgroundColor: const Color(
                              0xFFF5FAFF,
                            ), // Very Light Blue (odd rows)
                            alternateRowBackgroundColor: const Color(
                              0xFFE3F2FD,
                            ), // Very Light Blue (even rows)
                            useAlternateRows: true,
                          ),

                      // Definisi Kolom (Semua Header Center, Data Angka Right Align)
                      columns: [
                        AdaptiveTableColumn<Data>(
                          id: 'wilayah',
                          title: 'Kecamatan',
                          width: screenWidth * 0.37,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Kecamatan'),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                data.kecamatan,
                                style: TextStyle(
                                  fontWeight: isBold
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<Data>(
                          id: 'lk3',
                          title: 'Lk',
                          width: screenWidth * 0.26,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk', leftPadding: 25),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final val = _parseDouble(data.lk3);
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(val, 0),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: isBold
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.5,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<Data>(
                          id: 'pr3',
                          title: 'Pr',
                          width: screenWidth * 0.26,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Pr', leftPadding: 25),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final val = _parseDouble(data.pr3);
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(val, 0),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: isBold
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.5,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<Data>(
                          id: 'lkpr',
                          title: 'Lk+Pr',
                          width: screenWidth * 0.30,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk+Pr', leftPadding: 18),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final totalVal =
                                _parseDouble(data.lk3) + _parseDouble(data.pr3);
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(totalVal, 0),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: isBold
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.5,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                      ],

                      // Nilai data untuk sorting, pencarian, serta ekspor Excel & PDF
                      valueProviders: {
                        'wilayah': (d) => d.kecamatan,
                        'lk3': (d) => _parseDouble(d.lk3),
                        'pr3': (d) => _parseDouble(d.pr3),
                        'lkpr3': (d) =>
                            _parseDouble(d.lk3) + _parseDouble(d.pr3),
                      },

                      // Pengaturan Ekspor ke Excel dan PDF
                      showExport: true,
                      showPrint: false,
                      exportOptions: const TableExportOptions(
                        fileName: 'gini_rasio_jateng',
                        includeTotals: false,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    color: Colors.white,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Sumber Data : Hasil Proyeksi Penduduk dan Sensus Penduduk',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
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

// ignore_for_file: non_constant_identifier_names
class Data {
  final int id;
  final String kecamatan;
  final String lk3;
  final String pr3;
  final String tahun;

  Data({
    required this.id,
    required this.kecamatan,
    required this.lk3,
    required this.pr3,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      kecamatan: json['kecamatan'],
      lk3: json['lk3'],
      pr3: json['pr3'],
      tahun: json['tahun'],
    );
  }
}
