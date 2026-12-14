import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/body_grafik_pddk_kecamatan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const JumlahPendudukKecamatanE());

class JumlahPendudukKecamatanE extends StatefulWidget {
  const JumlahPendudukKecamatanE({super.key});

  @override
  State<JumlahPendudukKecamatanE> createState() =>
      _JumlahPendudukKecamatanEState();
}

class _JumlahPendudukKecamatanEState extends State<JumlahPendudukKecamatanE> {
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
                          id: 'lk',
                          title: 'Lk',
                          width: screenWidth * 0.26,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk', leftPadding: 25),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final val = _parseDouble(data.lk);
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
                          id: 'pr',
                          title: 'Pr',
                          width: screenWidth * 0.26,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Pr', leftPadding: 25),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final val = _parseDouble(data.pr);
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
                                _parseDouble(data.lk) + _parseDouble(data.pr);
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
                        'lk': (d) => _parseDouble(d.lk),
                        'pr': (d) => _parseDouble(d.pr),
                        'lkpr': (d) => _parseDouble(d.lk) + _parseDouble(d.pr),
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
                        const SizedBox(width: 4),
                        FloatingActionButton(
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true).push(
                              CustomPageRoute(
                                child: const GrafikKecamatanFullScreenPage(),
                                direction: AxisDirection.left,
                              ),
                            );
                          },
                          foregroundColor: Colors.blue,
                          mini: true,
                          elevation: 2,
                          child: const Icon(Icons.bar_chart_sharp),
                        ),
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

class GrafikKecamatanFullScreenPage extends StatelessWidget {
  const GrafikKecamatanFullScreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: const SafeArea(
        child: SizedBox.expand(child: BodyGrafikPddkKecamatan()),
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
  final String lk;
  final String pr;
  final String tahun;

  Data({
    required this.id,
    required this.kecamatan,
    required this.lk,
    required this.pr,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      kecamatan: json['kecamatan'],
      lk: json['lk'],
      pr: json['pr'],
      tahun: json['tahun'],
    );
  }
}

class CustomPageRoute extends PageRouteBuilder {
  final Widget child;
  final AxisDirection direction;

  CustomPageRoute({required this.child, this.direction = AxisDirection.left})
    : super(
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (context, animation, secondaryAnimation) => child,
      );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => SlideTransition(
    position: Tween<Offset>(
      begin: getBeginOffset(),
      end: Offset.zero,
    ).animate(animation),
    child: child,
  );
  Offset getBeginOffset() {
    switch (direction) {
      case AxisDirection.up:
        return const Offset(0, 1);
      case AxisDirection.down:
        return const Offset(0, -1);
      case AxisDirection.right:
        return const Offset(-1, 0);
      case AxisDirection.left:
        return const Offset(1, 0);
    }
  }
}
