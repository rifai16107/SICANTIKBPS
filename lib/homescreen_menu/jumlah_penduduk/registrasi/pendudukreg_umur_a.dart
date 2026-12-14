// ignore_for_file: camel_case_types, prefer_interpolation_to_compose_strings

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_penduduk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';

class AgeGroupRow {
  final String id;
  final String kelompokUmur;
  final int lakiLaki;
  final int perempuan;
  final bool isTotal;

  const AgeGroupRow({
    required this.id,
    required this.kelompokUmur,
    required this.lakiLaki,
    required this.perempuan,
    this.isTotal = false,
  });

  int get jumlah => lakiLaki + perempuan;
}

class PendudukRegUmurA extends StatefulWidget {
  const PendudukRegUmurA({super.key});

  @override
  State<PendudukRegUmurA> createState() => _PendudukRegUmurAState();
}

class _PendudukRegUmurAState extends State<PendudukRegUmurA> {
  final RepositoryJumlahPenduduk _repositoryJumlahPenduduk =
      RepositoryJumlahPenduduk();
  late Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _repositoryJumlahPenduduk.getData();
  }

  int _parseCount(dynamic value) {
    return int.tryParse(value.toString().replaceAll(',', '').trim()) ?? 0;
  }

  List<AgeGroupRow> _buildAgeGroupRows(List<dynamic> items) {
    final lkItem = items[18];
    final prItem = items[19];

    final List<({String label, dynamic lkRaw, dynamic prRaw})> brackets = [
      (label: '0 - 4', lkRaw: lkItem.a, prRaw: prItem.a),
      (label: '5 - 9', lkRaw: lkItem.b, prRaw: prItem.b),
      (label: '10 - 14', lkRaw: lkItem.c, prRaw: prItem.c),
      (label: '15 - 19', lkRaw: lkItem.d, prRaw: prItem.d),
      (label: '20 - 24', lkRaw: lkItem.e, prRaw: prItem.e),
      (label: '25 - 29', lkRaw: lkItem.f, prRaw: prItem.f),
      (label: '30 - 34', lkRaw: lkItem.g, prRaw: prItem.g),
      (label: '35 - 39', lkRaw: lkItem.h, prRaw: prItem.h),
      (label: '40 - 44', lkRaw: lkItem.i, prRaw: prItem.i),
      (label: '45 - 49', lkRaw: lkItem.j, prRaw: prItem.j),
      (label: '50 - 54', lkRaw: lkItem.k, prRaw: prItem.k),
      (label: '55 - 59', lkRaw: lkItem.l, prRaw: prItem.l),
      (label: '60 - 64', lkRaw: lkItem.m, prRaw: prItem.m),
      (label: '65 - 69', lkRaw: lkItem.n, prRaw: prItem.n),
      (label: '70 - 74', lkRaw: lkItem.o, prRaw: prItem.o),
      (label: '75 +', lkRaw: lkItem.p, prRaw: prItem.p),
    ];

    int sumLk = 0;
    int sumPr = 0;

    final rows = <AgeGroupRow>[];
    for (int i = 0; i < brackets.length; i++) {
      final b = brackets[i];
      final lk = _parseCount(b.lkRaw);
      final pr = _parseCount(b.prRaw);
      sumLk += lk;
      sumPr += pr;

      rows.add(
        AgeGroupRow(
          id: 'age_$i',
          kelompokUmur: b.label,
          lakiLaki: lk,
          perempuan: pr,
        ),
      );
    }

    rows.add(
      AgeGroupRow(
        id: 'age_total',
        kelompokUmur: 'Jumlah',
        lakiLaki: sumLk,
        perempuan: sumPr,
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

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<dynamic>(
          future: _futureData,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Database Error'));
            }

            final bool isWaiting =
                snapshot.connectionState == ConnectionState.waiting ||
                !snapshot.hasData;
            final List<dynamic> isipendudukumur =
                (snapshot.data as List<dynamic>?) ?? [];

            if (!isWaiting && isipendudukumur.length <= 19) {
              return const Center(
                child: Text('Data kelompok umur tidak lengkap'),
              );
            }

            final List<AgeGroupRow> rows = isWaiting
                ? []
                : _buildAgeGroupRows(isipendudukumur);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AdaptiveTableLayout<AgeGroupRow>(
                    items: rows,
                    isLoading: isWaiting,
                    layoutMode: TableLayoutMode.table,
                    fillHeight: true,
                    showPagination: false,
                    showSelection: false,
                    showSearch: false,
                    showExport: true,
                    showPrint: false,
                    density: TableDensity.compact,
                    rowKey: (row) => row.id,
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
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'kelompok_umur',
                        title: 'Kelompok Umur',
                        width: screenWidth * 0.35,
                        pin: ColumnPin.start,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Kelompok Umur', leftPadding: 10),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.center,
                            child: Text(
                              row.kelompokUmur,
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
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'laki_laki',
                        title: 'Laki-Laki',
                        width: screenWidth * 0.25,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Laki-Laki', leftPadding: 15),
                        valueFormatter: (v) =>
                            Format.convertTo(v as int?, 0),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              Format.convertTo(row.lakiLaki, 0),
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
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'perempuan',
                        title: 'Perempuan',
                        width: screenWidth * 0.25,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Perempuan', leftPadding: 15),
                        valueFormatter: (v) =>
                            Format.convertTo(v as int?, 0),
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
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'jumlah',
                        title: 'Lk + Pr',
                        width: screenWidth * 0.28,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Lk + Pr', leftPadding: 10),
                        valueFormatter: (v) =>
                            Format.convertTo(v as int?, 0),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              Format.convertTo(row.jumlah, 0),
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
                      'kelompok_umur': (r) => r.kelompokUmur,
                      'laki_laki': (r) => r.lakiLaki,
                      'perempuan': (r) => r.perempuan,
                      'jumlah': (r) => r.jumlah,
                    },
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
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sumber Data : Dinas Kependudukan dan Pencatatan Sipil Kabupaten Cilacap',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}