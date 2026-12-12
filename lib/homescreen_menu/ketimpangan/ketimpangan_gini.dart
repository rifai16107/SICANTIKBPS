import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/restAPI/repository_ketimpangan_gini.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:flutter/material.dart';

class KetimpanganGini extends StatefulWidget {
  const KetimpanganGini({Key? key}) : super(key: key);

  @override
  State<KetimpanganGini> createState() => _KetimpanganGiniState();
}

RepositoryKetimpanganGini repositoryginicilacap = RepositoryKetimpanganGini();

class _KetimpanganGiniState extends State<KetimpanganGini> {
  late List<_ChartData> data;
  late TooltipBehavior tooltip;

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
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
        ),
      ),
      body: FutureBuilder(
        future: repositoryginicilacap.getData(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            List isiginirasio = snapshot.data as List;
            return ListView.builder(
              itemCount: 1,
              itemBuilder: (context, index) {
                String thn0 = isiginirasio[0].tahun_0;
                String thn1 = isiginirasio[0].tahun.substring(0, 4);
                String thn2 = isiginirasio[0].tahun.substring(5, 9);
                String thn3 = isiginirasio[0].tahun.substring(10, 14);

                String kabupaten = isiginirasio[0].wilayah.substring(6, 13);
                double gini0 = double.parse(isiginirasio[0].gini2020);
                double gini1 = double.parse(isiginirasio[0].gini2021);
                double gini2 = double.parse(isiginirasio[0].gini2022);
                double gini3 = double.parse(isiginirasio[0].gini2023);

                data = [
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

                tooltip = TooltipBehavior(enable: true);

                return Container(
                  margin: const EdgeInsets.all(6),
                  child: Column(
                    children: <Widget>[
                      Container(
                        height: screenHeight * 0.10,
                        margin: const EdgeInsets.only(bottom: 5),
                        color: Colors.transparent,
                        child: Center(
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
                      ),

                      // AdaptiveTableLayout with built-in Excel & PDF export
                      SizedBox(
                        height: 350,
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
                                accentColor: const Color.fromARGB(
                                  255,
                                  236,
                                  152,
                                  24,
                                ),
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
                                alternateRowBackgroundColor:
                                    const Color.fromARGB(51, 228, 200, 108),
                                useAlternateRows: true,
                              ),
                          columns: [
                            AdaptiveTableColumn<_GiniRow>(
                              id: 'tahun',
                              title: 'Tahun',
                              width: screenWidth * 0.47,
                              alignment: TableColumnAlignment.center,
                            ),
                            AdaptiveTableColumn<_GiniRow>(
                              id: 'gini',
                              title: 'Gini Rasio',
                              width: screenWidth * 0.47,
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

                      // Grafik
                      SizedBox(
                        height: screenHeight * 0.35,
                        width: screenWidth,
                        child: SfCartesianChart(
                          title: ChartTitle(
                            text:
                                'Gini Rasio Kabupaten Cilacap Tahun $thn0 - $thn3',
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
                          legend: Legend(
                            overflowMode: LegendItemOverflowMode.wrap,
                            textStyle: const TextStyle(fontSize: 11),
                            isVisible: false,
                            position: LegendPosition.bottom,
                          ),
                          primaryYAxis: NumericAxis(
                            majorGridLines: const MajorGridLines(width: 0),
                            minimum: 0,
                            maximum: 0.6,
                            interval: 0.1,
                          ),
                          tooltipBehavior: tooltip,
                          series: <CartesianSeries>[
                            ColumnSeries<_ChartData, String>(
                              dataSource: data,
                              xValueMapper: (_ChartData data, _) => data.x,
                              yValueMapper: (_ChartData data, _) => data.y,
                              width: 0.6,
                              spacing: 0.3,
                              dataLabelSettings: const DataLabelSettings(
                                isVisible: true,
                                textStyle: TextStyle(fontSize: 10),
                              ),
                              name: 'Gini Rasio',
                              color: const Color.fromARGB(255, 240, 164, 50),
                            ),
                            LineSeries<_ChartData, String>(
                              dataSource: data,
                              xValueMapper: (_ChartData data, _) => data.x,
                              yValueMapper: (_ChartData data, _) => data.y,
                              markerSettings: const MarkerSettings(
                                isVisible: true,
                              ),
                              dataLabelSettings: const DataLabelSettings(
                                isVisible: false,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Kriteria Oshima
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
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
            );
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Database Error'));
          } else {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }
        },
      ),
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
