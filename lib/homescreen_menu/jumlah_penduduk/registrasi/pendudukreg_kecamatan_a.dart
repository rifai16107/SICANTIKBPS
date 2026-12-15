// ignore_for_file: camel_case_types

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_penduduk_kecamatan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';

class Data {
  final int index;
  final String kecamatan;
  final String lk1;
  final String pr1;
  final bool isTotal;

  const Data({
    required this.index,
    required this.kecamatan,
    required this.lk1,
    required this.pr1,
    this.isTotal = false,
  });
}

class PendudukRegKecamatanA extends StatefulWidget {
  const PendudukRegKecamatanA({super.key});

  @override
  State<PendudukRegKecamatanA> createState() => _PendudukRegKecamatanAState();
}

class _PendudukRegKecamatanAState extends State<PendudukRegKecamatanA> {
  final RepositoryJumlahPendudukKecamatan _jumlahPendudukKecamatan =
      RepositoryJumlahPendudukKecamatan();
  late final Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _jumlahPendudukKecamatan.getData();
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  /// Bold only for exact "Cilacap" (excludes Cilacap Selatan, Tengah, Utara).
  bool _isCilacapBoldRow(Data data) {
    return data.kecamatan.trim().toLowerCase() == 'kab. cilacap';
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

  List<Data> _mapItems(List rawList) {
    final List<Data> items = [];

    // Rows 1..24 (indices 0..23)
    final int count = rawList.length >= 24 ? 24 : rawList.length;
    for (int i = 0; i < count; i++) {
      final item = rawList[i];
      items.add(
        Data(
          index: i,
          kecamatan: '${item.kecamatan}',
          lk1: item.lkreg1.toString(),
          pr1: item.prreg1.toString(),
        ),
      );
    }

    // Row 25 (index 24) as total row
    if (rawList.length >= 25) {
      final totalItem = rawList[24];
      items.add(
        Data(
          index: 24,
          kecamatan: ' ${totalItem.kecamatan}',
          lk1: totalItem.lkreg1.toString(),
          pr1: totalItem.prreg1.toString(),
          isTotal: true,
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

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
          final List<Data> items = _mapItems(rawList);

          return Column(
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
                  columns: [
                    AdaptiveTableColumn<Data>(
                      id: 'wilayah',
                      title: 'Kecamatan',
                      width: screenWidth * 0.37,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (context) => _centeredHeader('Kecamatan'),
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
                      id: 'lkreg1',
                      title: 'Lk',
                      width: screenWidth * 0.26,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (context) =>
                          _centeredHeader('Lk', leftPadding: 25),
                      valueFormatter: (v) => Format.convertTo(v as double?, 0),
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        final val = _parseDouble(data.lk1);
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
                      id: 'prreg1',
                      title: 'Pr',
                      width: screenWidth * 0.26,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (context) =>
                          _centeredHeader('Pr', leftPadding: 25),
                      valueFormatter: (v) => Format.convertTo(v as double?, 0),
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        final val = _parseDouble(data.pr1);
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
                      id: 'lkreg1_prreg1',
                      title: 'Lk+Pr',
                      width: screenWidth * 0.30,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (context) =>
                          _centeredHeader('Lk+Pr', leftPadding: 18),
                      valueFormatter: (v) => Format.convertTo(v as double?, 0),
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        final totalVal =
                            _parseDouble(data.lk1) + _parseDouble(data.pr1);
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
                    'lkreg1': (d) => _parseDouble(d.lk1),
                    'prreg1': (d) => _parseDouble(d.pr1),
                    'lkreg1_prreg1': (d) =>
                        _parseDouble(d.lk1) + _parseDouble(d.pr1),
                  },
                  // Pengaturan Ekspor ke Excel dan PDF
                  showExport: true,
                  showPrint: false,
                  exportOptions: const TableExportOptions(
                    fileName: 'penduduk_reg_kecamatan_a',
                    includeTotals: false,
                  ),
                ),
              ),
              Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(top: 4, left: 4, bottom: 10),
                child: const Text(
                  ' Sumber Data : Hasil Registrasi (Dinas Kependudukan dan Pencatatan Sipil Kabupaten Cilacap)',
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
