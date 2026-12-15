import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/body_grafik_pddk_kelum.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const JumlahPendudukUmurE());

class RowPendudukUmur {
  final String label;
  final double laki;
  final double perempuan;
  final bool isTotal;

  const RowPendudukUmur({
    required this.label,
    required this.laki,
    required this.perempuan,
    this.isTotal = false,
  });

  double get total => laki + perempuan;
}

class JumlahPendudukUmurE extends StatefulWidget {
  const JumlahPendudukUmurE({super.key});

  @override
  State<JumlahPendudukUmurE> createState() => _JumlahPendudukUmurEState();
}

class _JumlahPendudukUmurEState extends State<JumlahPendudukUmurE> {
  late Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  double _parseDouble(String value) =>
      double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;

  
  /// Transposes row 1 (index 0) and row 2 (index 1) so each field (a..p, total)
  /// becomes a row, and Laki-laki / Perempuan / Lk+Pr are columns.
  List<RowPendudukUmur> _buildTransposedRows(List<Data> allItems) {
    if (allItems.isEmpty) return [];

    // 1-based row 1 -> index 0; 1-based row 2 -> index 1.
    const int idxRow1 = 0;
    const int idxRow2 = 1;

    final Data row1 = allItems[idxRow1];
    final Data row2 = allItems.length > idxRow2 ? allItems[idxRow2] : row1;

    final Data lakiItem = row1;
    final Data perempuanItem = row2;

    final fieldEntries = <MapEntry<String, String Function(Data)>>[
      MapEntry('0 - 4', (d) => d.a),
      MapEntry('5 - 9', (d) => d.b),
      MapEntry('10 - 14', (d) => d.c),
      MapEntry('15 - 19', (d) => d.d),
      MapEntry('20 - 24', (d) => d.e),
      MapEntry('25 - 29', (d) => d.f),
      MapEntry('30 - 34', (d) => d.g),
      MapEntry('35 - 39', (d) => d.h),
      MapEntry('40 - 44', (d) => d.i),
      MapEntry('45 - 49', (d) => d.j),
      MapEntry('50 - 54', (d) => d.k),
      MapEntry('55 - 59', (d) => d.l),
      MapEntry('60 - 64', (d) => d.m),
      MapEntry('65 - 69', (d) => d.n),
      MapEntry('70 - 74', (d) => d.o),
      MapEntry('75+', (d) => d.p),
    ];

    final rows = <RowPendudukUmur>[];

    for (final entry in fieldEntries) {
      rows.add(
        RowPendudukUmur(
          label: entry.key,
          laki: _parseDouble(entry.value(lakiItem)),
          perempuan: _parseDouble(entry.value(perempuanItem)),
        ),
      );
    }

    rows.add(
      RowPendudukUmur(
        label: 'Jumlah',
        laki: _parseDouble(lakiItem.total),
        perempuan: _parseDouble(perempuanItem.total),
        isTotal: true,
      ),
    );

    return rows;
  }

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
    final double screenWidth = MediaQuery.of(context).size.width;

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

              final List<Data> allItems = snapshot.data ?? [];
              final List<RowPendudukUmur> items =
                  snapshot.connectionState == ConnectionState.waiting
                  ? []
                  : _buildTransposedRows(allItems);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AdaptiveTableLayout<RowPendudukUmur>(
                      items: items,
                      isLoading:
                          snapshot.connectionState == ConnectionState.waiting,
                      layoutMode: TableLayoutMode.table,
                      fillHeight: true,
                      showPagination: false,
                      showSelection: false,
                      showSearch: false,
                      density: TableDensity.compact,
                      theme:
                          AdaptiveTableTheme.light(
                            context,
                            accentColor: const Color(0xFF0D47A1),
                          ).copyWith(
                            headerBackgroundColor: const Color(0xFF0D47A1),
                            headerTextStyle: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.white,
                            ),
                            rowBackgroundColor: const Color(0xFFF5FAFF),
                            alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                            useAlternateRows: true,
                          ),
                      columns: [
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'kelompok_umur',
                          title: 'Kelompok\n' 
                                 'Umur',
                          width: screenWidth * 0.35,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Kelompok Umur',leftPadding: 10),
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.center,
                              child: Text(
                                row.label,
                                style: TextStyle(
                                  fontWeight: row.isTotal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.5,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'laki',
                          title: 'Lk',
                          width: screenWidth * 0.25,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk', leftPadding: 15),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(row.laki, 0),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: row.isTotal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.0,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'perempuan',
                          title: 'Pr',
                          width: screenWidth * 0.25,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Pr', leftPadding: 15),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(row.perempuan, 0),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: row.isTotal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.0,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'total',
                          title: 'Lk+Pr',
                          width: screenWidth * 0.28,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk+Pr', leftPadding: 10),
                          valueFormatter: (v) =>
                              Format.convertTo(v as double?, 0),
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(row.total, 0),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: row.isTotal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12.0,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      valueProviders: {
                        'kelompok_umur': (r) => r.label,
                        'laki': (r) => r.laki,
                        'perempuan': (r) => r.perempuan,
                        'total': (r) => r.total,
                      },
                      showExport: true,
                      showPrint: false,
                      exportOptions: const TableExportOptions(
                        fileName: 'penduduk_umur_jenis_kelamin',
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
                                child: const GrafikPddkKelumFullScreenPage(),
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
class GrafikPddkKelumFullScreenPage extends StatelessWidget {
  const GrafikPddkKelumFullScreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: const SafeArea(
        child: SizedBox.expand(child: BodyGrafikPddkKelum()),
      ),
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

// ignore_for_file: non_constant_identifier_names
class Data {
  final int id;
  final String gender;
  final String a;
  final String b;
  final String c;
  final String d;
  final String e;
  final String f;
  final String g;
  final String h;
  final String i;
  final String j;
  final String k;
  final String l;
  final String m;
  final String n;
  final String o;
  final String p;
  final String total;
  final String tahun;
  final String created_at;
  final String updated_at;

  Data({
    required this.id,
    required this.gender,
    required this.a,
    required this.b,
    required this.c,
    required this.d,
    required this.e,
    required this.f,
    required this.g,
    required this.h,
    required this.i,
    required this.j,
    required this.k,
    required this.l,
    required this.m,
    required this.n,
    required this.o,
    required this.p,
    required this.total,
    required this.tahun,
    required this.created_at,
    required this.updated_at,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      gender: json['gender'],
      a: json['a'],
      b: json['b'],
      c: json['c'],
      d: json['d'],
      e: json['e'],
      f: json['f'],
      g: json['g'],
      h: json['h'],
      i: json['i'],
      j: json['j'],
      k: json['k'],
      l: json['l'],
      m: json['m'],
      n: json['n'],
      o: json['o'],
      p: json['p'],
      total: json['total'],
      tahun: json['tahun'],
      created_at: json['created_at'],
      updated_at: json['updated_at'],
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
