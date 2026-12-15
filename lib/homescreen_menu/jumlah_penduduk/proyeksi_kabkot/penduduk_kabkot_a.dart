// ignore_for_file: camel_case_types

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_penduduk_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';

class KabkotData {
  final String wilayah;
  final double lk1;
  final double pr1;
  final bool isSummary;

  const KabkotData({
    required this.wilayah,
    required this.lk1,
    required this.pr1,
    this.isSummary = false,
  });

  double get total => lk1 + pr1;
}

class JumlahPendudukKabkotA extends StatefulWidget {
  const JumlahPendudukKabkotA({super.key});

  @override
  State<JumlahPendudukKabkotA> createState() => _JumlahPendudukKabkotAState();
}

class _JumlahPendudukKabkotAState extends State<JumlahPendudukKabkotA> {
  final RepositoryJumlahPendudukKabkot _jumlahPendudukKabkot =
      RepositoryJumlahPendudukKabkot();
  late final Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _jumlahPendudukKabkot.getData();
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '').trim()) ?? 0.0;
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

  List<KabkotData> _mapItems(List rawList) {
    final List<KabkotData> items = [];

    // 35 Kab/Kota rows (indices 0..34)
    final int kabkotCount = rawList.length >= 35 ? 35 : rawList.length;
    for (int i = 0; i < kabkotCount; i++) {
      final item = rawList[i];
      items.add(
        KabkotData(
          wilayah: item.wilayah.toString(),
          lk1: _parseDouble(item.lk1),
          pr1: _parseDouble(item.pr1),
        ),
      );
    }

    // Province total row (index 35)
    if (rawList.length >= 36) {
      final provItem = rawList[35];
      items.add(
        KabkotData(
          wilayah: provItem.wilayah.toString(),
          lk1: _parseDouble(provItem.lk1),
          pr1: _parseDouble(provItem.pr1),
          isSummary: true,
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    //final double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder(
        future: _futureData,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Database Error'));
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final List rawList = snapshot.hasData ? (snapshot.data as List) : [];
          final List<KabkotData> items = _mapItems(rawList);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Extra horizontal width (e.g., 16px = 8px left + 8px right) to trim built-in frame margin
                    const double horizontalBleed = 24.0;
                    final double tableWidth =
                        constraints.maxWidth + horizontalBleed;

                    return ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.center,
                        minWidth: tableWidth,
                        maxWidth: tableWidth,
                        minHeight: constraints.maxHeight,
                        maxHeight: constraints.maxHeight,
                        child: SizedBox(
                          width: tableWidth,
                          height: constraints.maxHeight,
                          child: AdaptiveTableLayout<KabkotData>(
                            items: items,
                            isLoading:
                                snapshot.connectionState ==
                                ConnectionState.waiting,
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
                                  headerBackgroundColor: const Color(
                                    0xFF0D47A1,
                                  ),
                                  headerTextStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.white,
                                  ),
                                  rowBackgroundColor: const Color(0xFFF5FAFF),
                                  alternateRowBackgroundColor: const Color(
                                    0xFFE3F2FD,
                                  ),
                                  useAlternateRows: true,
                                ),
                            columns: [
                              AdaptiveTableColumn<KabkotData>(
                                id: 'wilayah',
                                title: 'Kabupaten/Kota',
                                width: tableWidth * 0.38,
                                pin: ColumnPin.start,
                                alignment: TableColumnAlignment.center,
                                headerBuilder: (context) =>
                                    _centeredHeader('Kabupaten/Kota'),
                                cellBuilder: (context, data) {
                                  final isBold = data.isSummary;
                                  return Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      data.wilayah,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: isBold
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: 13,
                                        color: const Color.fromARGB(
                                          255,
                                          17,
                                          17,
                                          17,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              AdaptiveTableColumn<KabkotData>(
                                id: 'lk1',
                                title: 'Lk',
                                width: tableWidth * 0.28,
                                alignment: TableColumnAlignment.center,
                                headerBuilder: (context) =>
                                    _centeredHeader('Lk'),
                                valueFormatter: (v) =>
                                    Format.convertTo(v as double?, 0),
                                cellBuilder: (context, data) {
                                  final isBold = data.isSummary;
                                  return Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      Format.convertTo(data.lk1, 0),
                                      textAlign: TextAlign.right,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: isBold
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: 12.5,
                                        color: const Color.fromARGB(
                                          255,
                                          17,
                                          17,
                                          17,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              AdaptiveTableColumn<KabkotData>(
                                id: 'pr1',
                                title: 'Pr',
                                width: tableWidth * 0.28,
                                alignment: TableColumnAlignment.center,
                                headerBuilder: (context) =>
                                    _centeredHeader('Pr'),
                                valueFormatter: (v) =>
                                    Format.convertTo(v as double?, 0),
                                cellBuilder: (context, data) {
                                  final isBold = data.isSummary;
                                  return Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      Format.convertTo(data.pr1, 0),
                                      textAlign: TextAlign.right,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: isBold
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: 12.5,
                                        color: const Color.fromARGB(
                                          255,
                                          17,
                                          17,
                                          17,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              AdaptiveTableColumn<KabkotData>(
                                id: 'lkpr',
                                title: 'Lk+Pr',
                                width: tableWidth * 0.30,
                                alignment: TableColumnAlignment.center,
                                headerBuilder: (context) =>
                                    _centeredHeader('Lk+Pr'),
                                valueFormatter: (v) =>
                                    Format.convertTo(v as double?, 0),
                                cellBuilder: (context, data) {
                                  final isBold = data.isSummary;
                                  return Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      Format.convertTo(data.total, 0),
                                      textAlign: TextAlign.right,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: isBold
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: 12.5,
                                        color: const Color.fromARGB(
                                          255,
                                          17,
                                          17,
                                          17,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                            valueProviders: {
                              'wilayah': (d) => d.wilayah,
                              'lk1': (d) => d.lk1,
                              'pr1': (d) => d.pr1,
                              'lkpr': (d) => d.total,
                            },
                            showExport: true,
                            showPrint: false,
                            exportOptions: const TableExportOptions(
                              fileName: 'jumlah_penduduk_kabkot_a',
                              includeTotals: false,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(top: 4, left: 4, bottom: 10),
                child: const Text(
                  ' Sumber Data : Proyeksi Penduduk Berdasarkan Hasil SP2020',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.normal),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
