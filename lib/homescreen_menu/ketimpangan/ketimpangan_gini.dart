import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:flutter/material.dart';

class KetimpanganGini extends StatefulWidget {
  const KetimpanganGini({super.key});

  @override
  State<KetimpanganGini> createState() => _KetimpanganGiniState();
}

class _KetimpanganGiniState extends State<KetimpanganGini> {
  // Return both row 1 (index 0) and the Cilacap data
  late Future<({Data firstRow, Data cilacap})> _cilacapFuture;
  late TooltipBehavior _tooltip;

  @override
  void initState() {
    super.initState();
    _cilacapFuture = fetchCilacapData();
    _tooltip = TooltipBehavior(enable: true);
  }

  // Fetch all data, keep row 1, and filter for Cilacap
  Future<({Data firstRow, Data cilacap})> fetchCilacapData() async {
    var url = Uri.parse('https://bps-3301-asap.my.id/api/ketimpangan-gini');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      var cokk = jsonDecode(response.body);
      List<Data> allData = (cokk['data'] as List)
          .map((data) => Data.fromJson(data))
          .toList();

      if (allData.isEmpty) {
        throw Exception('Data kosong');
      }

      // Row 1 is at index 0
      final Data firstRowData = allData.first;

      // Find the record matching Cilacap (case-insensitive)
      final Data cilacapData = allData.firstWhere(
        (item) => item.wilayah.toLowerCase().contains('cilacap'),
        orElse: () => throw Exception('Data Kabupaten Cilacap tidak ditemukan'),
      );

      return (firstRow: firstRowData, cilacap: cilacapData);
    } else {
      throw Exception('Unexpected error occurred! (${response.statusCode})');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ketimpangan Berdasarkan Gini Rasio',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
        ),
      ),
      body: FutureBuilder<({Data firstRow, Data cilacap})>(
        future: _cilacapFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Error: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('Data tidak tersedia'));
          }

          final Data firstRow = snapshot.data!.firstRow;
          final Data cilacapData = snapshot.data!.cilacap;
          final String tahunStr = cilacapData.tahun;

          // thn0 from field tahun_0 of row 1
          final String thn0 = firstRow.tahun0;

          // thn1, thn2, thn3 from substrings of tahun
          final String thn1 = tahunStr.length >= 4
              ? tahunStr.substring(0, 4)
              : '';
          final String thn2 = tahunStr.length >= 9
              ? tahunStr.substring(5, 9)
              : '';
          final String thn3 = tahunStr.length >= 14
              ? tahunStr.substring(10, 14)
              : '';

          // Clean region name (e.g., "Kab. Cilacap" -> "Cilacap")
          final String kabupaten = cilacapData.wilayah.length >= 7
              ? cilacapData.wilayah.substring(6).trim()
              : cilacapData.wilayah.trim();

          final double gini0 = double.tryParse(cilacapData.gini2020) ?? 0.0;
          final double gini1 = double.tryParse(cilacapData.gini2021) ?? 0.0;
          final double gini2 = double.tryParse(cilacapData.gini2022) ?? 0.0;
          final double gini3 = double.tryParse(cilacapData.gini2023) ?? 0.0;

          final List<_ChartData> chartData = [
            _ChartData(thn0, gini0),
            _ChartData(thn1, gini1),
            _ChartData(thn2, gini2),
            _ChartData(thn3, gini3),
          ];

          final List<_GiniRow> tableRows = [
            _GiniRow(tahun: thn0, gini: gini0),
            _GiniRow(tahun: thn1, gini: gini1),
            _GiniRow(tahun: thn2, gini: gini2),
            _GiniRow(tahun: thn3, gini: gini3),
          ];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 4,
                  ),
                  child: Text(
                    'Tingkat Ketimpangan Berdasarkan Angka Gini Rasio Tahun $thn0-$thn3 di Kabupaten $kabupaten',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Robo',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                // Table
                SizedBox(
                  height: 352,
                  width: screenWidth,
                  child: AdaptiveTableLayout<_GiniRow>(
                    layoutMode: TableLayoutMode.table,
                    showSelection: false,
                    showPagination: false,
                    showSearch: false,
                    showPrint: false,
                    items: tableRows,
                    rowKey: (row) => row.tahun,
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
                      AdaptiveTableColumn<_GiniRow>(
                        id: 'tahun',
                        title: 'Tahun',
                        width: screenWidth * 0.46,
                        alignment: TableColumnAlignment.center,
                      ),
                      AdaptiveTableColumn<_GiniRow>(
                        id: 'gini',
                        title: 'Gini Rasio',
                        width: screenWidth * 0.46,
                        alignment: TableColumnAlignment.center,
                        valueFormatter: (value) =>
                            Format.convertTo(value as double, 3),
                      ),
                    ],
                    valueProviders: {
                      'tahun': (row) => row.tahun,
                      'gini': (row) => row.gini,
                    },
                  ),
                ),

                const Divider(thickness: 1),

                // Chart
                SizedBox(
                  height: screenHeight * 0.35,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Gini Rasio Kabupaten $kabupaten Tahun $thn0 - $thn3',
                      alignment: ChartAlignment.center,
                      textStyle: const TextStyle(
                        color: Color.fromARGB(255, 10, 10, 10),
                        fontFamily: 'Roboto',
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    primaryXAxis: CategoryAxis(),
                    primaryYAxis: NumericAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 0.6,
                      interval: 0.1,
                    ),
                    tooltipBehavior: _tooltip,
                    series: <CartesianSeries>[
                      ColumnSeries<_ChartData, String>(
                        dataSource: chartData,
                        xValueMapper: (_ChartData data, _) => data.x,
                        yValueMapper: (_ChartData data, _) => data.y,
                        width: 0.6,
                        spacing: 0.3,
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        name: 'Gini Rasio',
                        color: const Color.fromARGB(255, 22, 18, 236),
                      ), // Dark/Medium Blue

                      LineSeries<_ChartData, String>(
                        dataSource: chartData,
                        xValueMapper: (_ChartData data, _) => data.x,
                        yValueMapper: (_ChartData data, _) => data.y,
                        color: Colors.red,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          color: Colors.red, // Optional: fill color of the dots
                          borderColor: Colors
                              .white, // Optional: outline color of the dots
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: false,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Criteria Notes
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Menurut Oshima, Kriteria Ketimpangan Berdasarkan Gini Rasio sebagai berikut:",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        "1. Ketimpangan rendah jika Gini Rasio < 0,35",
                        style: TextStyle(fontSize: 12),
                      ),
                      Text(
                        "2. Ketimpangan sedang jika Gini Rasio 0,35 - 0,50",
                        style: TextStyle(fontSize: 12),
                      ),
                      Text(
                        "3. Ketimpangan tinggi jika Gini Rasio > 0,50",
                        style: TextStyle(fontSize: 12),
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Menurut Michael Todaro (Ekonom Italia), Kriteria Ketimpangan Berdasarkan Gini Rasio sebagai berikut:",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        "1. Ketimpangan rendah jika Gini Rasio 0,20 - 0,35",
                        style: TextStyle(fontSize: 12),
                      ),
                      Text(
                        "2. Ketimpangan sedang jika Gini Rasio 0,36 - 0,49",
                        style: TextStyle(fontSize: 12),
                      ),
                      Text(
                        "3. Ketimpangan tinggi jika Gini Rasio 0,50 - 0,70",
                        style: TextStyle(fontSize: 12),
                      ),
                      SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class Data {
  final int id;
  final String wilayah;
  final String gini2020;
  final String gini2021;
  final String gini2022;
  final String gini2023;
  final String tahun;
  final String tahun0;

  Data({
    required this.id,
    required this.wilayah,
    required this.gini2020,
    required this.gini2021,
    required this.gini2022,
    required this.gini2023,
    required this.tahun,
    required this.tahun0,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      wilayah: json['wilayah']?.toString() ?? '',
      gini2020: json['gini2020']?.toString() ?? '0',
      gini2021: json['gini2021']?.toString() ?? '0',
      gini2022: json['gini2022']?.toString() ?? '0',
      gini2023: json['gini2023']?.toString() ?? '0',
      tahun: json['tahun']?.toString() ?? '',
      tahun0: json['tahun_0']?.toString() ?? '',
    );
  }
}

class _GiniRow {
  final String tahun;
  final double gini;
  _GiniRow({required this.tahun, required this.gini});
}

class _ChartData {
  _ChartData(this.x, this.y);
  final String x;
  final double? y;
}
