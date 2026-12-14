// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/restAPI/repository_ketimpangan.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';

class ketimpanganBankDuniaContent extends StatefulWidget {
  const ketimpanganBankDuniaContent({super.key});

  @override
  State<ketimpanganBankDuniaContent> createState() =>
      _ketimpanganBankDuniaContentState();
}

RepositoryKetimpangan repositoryketimpangan = RepositoryKetimpangan();

class _ketimpanganBankDuniaContentState
    extends State<ketimpanganBankDuniaContent> {
  Future? _futureKetimpangan;
  final TooltipBehavior tooltip = TooltipBehavior(enable: true);

  @override
  void initState() {
    super.initState();
    _futureKetimpangan = repositoryketimpangan.getData();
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
          'Ketimpangan (Kriteria Bank Dunia)',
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
      body: Container(
        padding: const EdgeInsets.all(2),
        child: FutureBuilder(
          future: _futureKetimpangan ??= repositoryketimpangan.getData(),
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              List isiketimpangan = snapshot.data as List;

              String th1 = isiketimpangan[0].created_at.substring(0, 4);
              String th2 = isiketimpangan[1].created_at.substring(0, 4);
              String th3 = isiketimpangan[2].created_at.substring(0, 4);
              String th4 = isiketimpangan[3].created_at.substring(0, 4);
              String th5 = isiketimpangan[4].created_at.substring(0, 4);

              double PddkRendah1 = double.parse(isiketimpangan[0].rendah);
              double PddkRendah2 = double.parse(isiketimpangan[1].rendah);
              double PddkRendah3 = double.parse(isiketimpangan[2].rendah);
              double PddkRendah4 = double.parse(isiketimpangan[3].rendah);
              double PddkRendah5 = double.parse(isiketimpangan[4].rendah);

              double PddkMenengah1 = double.parse(isiketimpangan[0].menengah);
              double PddkMenengah2 = double.parse(isiketimpangan[1].menengah);
              double PddkMenengah3 = double.parse(isiketimpangan[2].menengah);
              double PddkMenengah4 = double.parse(isiketimpangan[3].menengah);
              double PddkMenengah5 = double.parse(isiketimpangan[4].menengah);

              double PddkTinggi1 = double.parse(isiketimpangan[0].tinggi);
              double PddkTinggi2 = double.parse(isiketimpangan[1].tinggi);
              double PddkTinggi3 = double.parse(isiketimpangan[2].tinggi);
              double PddkTinggi4 = double.parse(isiketimpangan[3].tinggi);
              double PddkTinggi5 = double.parse(isiketimpangan[4].tinggi);

              final List<_BankDuniaRow> tableRows = [
                _BankDuniaRow(
                  kategori: 'Rendah (40%)',
                  th1: PddkRendah1,
                  th2: PddkRendah2,
                  th3: PddkRendah3,
                  th4: PddkRendah4,
                  th5: PddkRendah5,
                ),
                _BankDuniaRow(
                  kategori: 'Menengah (40%)',
                  th1: PddkMenengah1,
                  th2: PddkMenengah2,
                  th3: PddkMenengah3,
                  th4: PddkMenengah4,
                  th5: PddkMenengah5,
                ),
                _BankDuniaRow(
                  kategori: 'Tinggi (20%)',
                  th1: PddkTinggi1,
                  th2: PddkTinggi2,
                  th3: PddkTinggi3,
                  th4: PddkTinggi4,
                  th5: PddkTinggi5,
                ),
                _BankDuniaRow(
                  kategori: 'Jumlah',
                  th1: PddkRendah1 + PddkMenengah1 + PddkTinggi1,
                  th2: PddkRendah2 + PddkMenengah2 + PddkTinggi2,
                  th3: PddkRendah3 + PddkMenengah3 + PddkTinggi3,
                  th4: PddkRendah4 + PddkMenengah4 + PddkTinggi4,
                  th5: PddkRendah5 + PddkMenengah5 + PddkTinggi5,
                  isTotal: true,
                ),
              ];

              final List<_ChartData> data = [
                _ChartData(th1, PddkRendah1, PddkMenengah1, PddkTinggi1),
                _ChartData(th2, PddkRendah2, PddkMenengah2, PddkTinggi2),
                _ChartData(th3, PddkRendah3, PddkMenengah3, PddkTinggi3),
                _ChartData(th4, PddkRendah4, PddkMenengah4, PddkTinggi4),
                _ChartData(th5, PddkRendah5, PddkMenengah5, PddkTinggi5),
              ];

              return SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 2,
                      ),
                      child: Text(
                        "Distribusi Persentase Pendapatan Penduduk Kabupaten Cilacap menurut Kriteria Bank Dunia, $th1-$th5",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 3,
                        horizontal: 3,
                      ),
                      child: Text(
                        'geser kolom berisi data untuk melihat isian baris/kolom lainnya',
                        style: TextStyle(
                          color: Color.fromARGB(255, 17, 17, 17),
                          fontWeight: FontWeight.normal,
                          fontSize: 11,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const Divider(
                      color: Colors.white,
                      height: 5,
                      thickness: 10,
                    ),

                    // Tabel menggunakan flutter_table_layout
                    SizedBox(
                      height: 305,
                      width: screenWidth,
                      child: AdaptiveTableLayout<_BankDuniaRow>(
                        items: tableRows,
                        rowKey: (row) => row.kategori,
                        layoutMode: TableLayoutMode.table,
                        showPagination: false,
                        showSelection: false,
                        showSearch: false,
                        showPrint: false,
                        density: TableDensity.compact,
                        theme:
                            AdaptiveTableTheme.light(
                              context,
                              accentColor: const Color(0xFF0D47A1),
                            ).copyWith(
                              headerBackgroundColor: const Color(0xFF0D47A1),
                              headerTextStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: Colors.white,
                              ),
                              rowBackgroundColor: const Color(0xFFF5FAFF),
                              alternateRowBackgroundColor: const Color(
                                0xFFE3F2FD,
                              ),
                              useAlternateRows: true,
                            ),
                        columns: [
                          AdaptiveTableColumn<_BankDuniaRow>(
                            id: 'kategori',
                            title: 'Desil Penduduk (%)',
                            width: screenWidth * 0.38,
                            pin: ColumnPin.start,
                            headerBuilder: (context) => const Center(
                              child: Text(
                                'Desil\nPenduduk (%)',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            cellBuilder: (context, row) => Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                row.kategori,
                                style: TextStyle(
                                  fontWeight: row.isTotal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            ),
                          ),
                          AdaptiveTableColumn<_BankDuniaRow>(
                            id: 'th1',
                            title: th1,
                            width: screenWidth * 0.24,
                            alignment: TableColumnAlignment.end,
                            headerBuilder: (context) => _buildHeader(th1),
                            cellBuilder: (context, row) =>
                                _buildCell(row.th1, row.isTotal),
                          ),
                          AdaptiveTableColumn<_BankDuniaRow>(
                            id: 'th2',
                            title: th2,
                            width: screenWidth * 0.24,
                            alignment: TableColumnAlignment.end,
                            headerBuilder: (context) => _buildHeader(th2),
                            cellBuilder: (context, row) =>
                                _buildCell(row.th2, row.isTotal),
                          ),
                          AdaptiveTableColumn<_BankDuniaRow>(
                            id: 'th3',
                            title: th3,
                            width: screenWidth * 0.24,
                            alignment: TableColumnAlignment.end,
                            headerBuilder: (context) => _buildHeader(th3),
                            cellBuilder: (context, row) =>
                                _buildCell(row.th3, row.isTotal),
                          ),
                          AdaptiveTableColumn<_BankDuniaRow>(
                            id: 'th4',
                            title: th4,
                            width: screenWidth * 0.24,
                            alignment: TableColumnAlignment.end,
                            headerBuilder: (context) => _buildHeader(th4),
                            cellBuilder: (context, row) =>
                                _buildCell(row.th4, row.isTotal),
                          ),
                          AdaptiveTableColumn<_BankDuniaRow>(
                            id: 'th5',
                            title: th5,
                            width: screenWidth * 0.24,
                            alignment: TableColumnAlignment.end,
                            headerBuilder: (context) => _buildHeader(th5),
                            cellBuilder: (context, row) =>
                                _buildCell(row.th5, row.isTotal),
                          ),
                        ],
                        valueProviders: {
                          'kategori': (r) => r.kategori,
                          'th1': (r) => r.th1,
                          'th2': (r) => r.th2,
                          'th3': (r) => r.th3,
                          'th4': (r) => r.th4,
                          'th5': (r) => r.th5,
                        },
                      ),
                    ),

                    const Divider(color: Colors.white, height: 5, thickness: 1),

                    // Grafik
                    SizedBox(
                      height: screenHeight * 0.75,
                      width: screenWidth * 0.9,
                      child: SfCartesianChart(
                        title: ChartTitle(
                          text:
                              'Distribusi Persentase Pendapatan Penduduk Kabupaten Cilacap menurut Kriteria Bank Dunia, $th1-$th5',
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
                          isVisible: true,
                          position: LegendPosition.bottom,
                        ),
                        primaryYAxis: NumericAxis(
                          majorGridLines: const MajorGridLines(width: 0),
                          minimum: 0,
                          maximum: 120,
                          interval: 20,
                        ),
                        tooltipBehavior: tooltip,
                        series: <CartesianSeries>[
                          StackedColumnSeries<_ChartData, String>(
                            dataSource: data,
                            xValueMapper: (_ChartData data, _) => data.x,
                            yValueMapper: (_ChartData data, _) => data.y,
                            dataLabelSettings: const DataLabelSettings(
                              isVisible: true,
                              textStyle: TextStyle(fontSize: 10),
                            ),
                            name: 'Pddk 40% bawah',
                            color: const Color.fromARGB(255, 240, 164, 50),
                          ),
                          StackedColumnSeries<_ChartData, String>(
                            dataSource: data,
                            xValueMapper: (_ChartData data, _) => data.x,
                            yValueMapper: (_ChartData data, _) => data.y1,
                            dataLabelSettings: const DataLabelSettings(
                              isVisible: true,
                              textStyle: TextStyle(fontSize: 10),
                            ),
                            name: 'Pddk 40% menengah',
                            color: const Color.fromARGB(255, 170, 240, 80),
                          ),
                          StackedColumnSeries<_ChartData, String>(
                            dataSource: data,
                            xValueMapper: (_ChartData data, _) => data.x,
                            yValueMapper: (_ChartData data, _) => data.y2,
                            dataLabelSettings: const DataLabelSettings(
                              isVisible: true,
                              textStyle: TextStyle(fontSize: 10),
                            ),
                            name: 'Pddk 20% tinggi',
                            color: Color.fromARGB(255, 94, 156, 236),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      child: const Text(
                        " Sentuh legenda untuk mengaktifkan/non aktifkan series",
                        style: TextStyle(
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ),
                    const Divider(
                      color: Colors.white,
                      height: 25,
                      thickness: 10,
                    ),
                  ],
                ),
              );
            }
            if (snapshot.hasError) {
              return const Text('Database Error');
            } else {
              return const Center(
                child: CircularProgressIndicator(strokeWidth: 3),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildHeader(String year) {
    return Center(
      child: Text(
        year,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildCell(double value, bool isTotal) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        Format.convertTo(value, 2),
        textAlign: TextAlign.right,
        style: TextStyle(
          fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          fontSize: 12.5,
          color: const Color.fromARGB(255, 17, 17, 17),
        ),
      ),
    );
  }
}

class _BankDuniaRow {
  final String kategori;
  final double th1;
  final double th2;
  final double th3;
  final double th4;
  final double th5;
  final bool isTotal;

  _BankDuniaRow({
    required this.kategori,
    required this.th1,
    required this.th2,
    required this.th3,
    required this.th4,
    required this.th5,
    this.isTotal = false,
  });
}

class _ChartData {
  _ChartData(this.x, this.y, this.y1, this.y2);

  final String x;
  final double? y;
  final double? y1;
  final double? y2;
}
