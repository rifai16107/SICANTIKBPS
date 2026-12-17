// ignore_for_file: file_names, camel_case_types

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/restAPI/repository_tpt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class TptRowData {
  final String jenisKelamin;
  final List<double> valuesByYear;
  final bool isTotal;

  const TptRowData({
    required this.jenisKelamin,
    required this.valuesByYear,
    this.isTotal = false,
  });
}

class AkTPT extends StatefulWidget {
  const AkTPT({super.key});

  @override
  State<AkTPT> createState() => _AkTPTState();
}

enum LegendShape { circle, rectangle }

class _AkTPTState extends State<AkTPT> {
  final RepositoryTpt repositoryTpt = RepositoryTpt();
  late final Future<dynamic> _futureData = repositoryTpt.getData();
  late final TooltipBehavior _tooltip = TooltipBehavior(enable: true);

  final double width = 7;
  int touchedGroupIndex = -1;

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 135.0;
  static const double _numColWidth = 88.0;
  static const double _headerRowHeight = 35.0;
  static const double _regularRowHeight = 16.0;
  static const double _totalRowHeight = 30.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 295.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => (v ?? 0.0).toStringAsFixed(2);

  String _cleanYear(dynamic rawVal) {
    final raw = rawVal?.toString().trim() ?? '';
    final match = RegExp(r'(19|20)\d{2}').firstMatch(raw);
    if (match != null) return match.group(0)!;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 4 ? digits.substring(0, 4) : raw;
  }

  Future<void> _showExportDestinationSheet(
    BuildContext context,
    Uint8List bytes,
    String fileName,
  ) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 2,
                  ),
                  child: Text(
                    'Ekspor: $fileName',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const Divider(),
                ListTile(
                  dense: true,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE3F2FD),
                    child: Icon(
                      Icons.download_rounded,
                      color: Color(0xFF0D47A1),
                    ),
                  ),
                  title: const Text(
                    'Simpan ke Penyimpanan HP',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Simpan langsung ke folder Download'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _saveToInternalStorage(context, bytes, fileName);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE3F2FD),
                    child: Icon(Icons.share_rounded, color: Color(0xFF0D47A1)),
                  ),
                  title: const Text(
                    'Kirim ke Google Drive, Email, dll.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Bagikan file melalui aplikasi lain'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _shareToOtherApps(context, bytes, fileName);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveToInternalStorage(
    BuildContext context,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      Directory? targetDir;

      if (Platform.isAndroid) {
        final status = await Permission.storage.status;
        if (!status.isGranted) {
          await Permission.storage.request();
        }

        final downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          targetDir = downloadDir;
        } else {
          targetDir = await getExternalStorageDirectory();
        }
      } else if (Platform.isIOS) {
        targetDir = await getApplicationDocumentsDirectory();
      } else {
        targetDir = await getDownloadsDirectory();
      }

      if (targetDir == null) {
        throw Exception('Direktori penyimpanan tidak ditemukan.');
      }

      final filePath = '${targetDir.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File tersimpan di:\n$filePath'),
          backgroundColor: _bluePrimary,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan file: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _shareToOtherApps(
    BuildContext context,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path)],
          subject: fileName,
          text: 'Data $fileName',
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membagikan file: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget _headerCell(String title) => SizedBox(
    height: _headerRowHeight,
    child: Center(
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12.5,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _dataCell(
    TptRowData row,
    String text, {
    required bool isNumeric,
  }) {
    final bool isTotalRow = row.isTotal;
    final double cellHeight = isTotalRow ? _totalRowHeight : _regularRowHeight;

    final Widget textChild = Text(
      text,
      maxLines: 1,
      softWrap: true,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontWeight: isTotalRow ? FontWeight.bold : FontWeight.normal,
        fontSize: isTotalRow ? 13.0 : 12.5,
        color: isTotalRow ? Colors.white : Colors.black,
      ),
    );

    if (!isTotalRow) {
      return SizedBox(
        height: cellHeight,
        child: Align(
          alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: textChild,
          ),
        ),
      );
    }

    return SizedBox(
      height: cellHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: -_colGapFillBleed,
            right: -_colGapFillBleed,
            child: const ColoredBox(color: _bluePrimary),
          ),
          Align(
            alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: textChild,
            ),
          ),
        ],
      ),
    );
  }

  AdaptiveTableColumn<TptRowData> _yearCol(String id, String title, int yearIdx) {
    return AdaptiveTableColumn<TptRowData>(
      id: id,
      title: title,
      width: _numColWidth,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _headerCell(title),
      valueFormatter: (v) => _fmt(v as double?),
      cellBuilder: (_, row) => _dataCell(
        row,
        _fmt(yearIdx < row.valuesByYear.length ? row.valuesByYear[yearIdx] : 0.0),
        isNumeric: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth =
        MediaQuery.of(context).size.width -
        MediaQuery.of(context).padding.left -
        MediaQuery.of(context).padding.right;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'TINGKAT PENGANGGURAN TERBUKA',
          style: TextStyle(fontSize: 16, color: Colors.white),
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
      body: FutureBuilder<dynamic>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Data Belum Tersedia"));
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final List isitpt = snapshot.data is List ? snapshot.data as List : [];
          if (isitpt.length < 5) {
            return const Center(child: Text("Data Belum Tersedia"));
          }

          final String th1 = isitpt[0].tahun.toString();
          final String th2 = isitpt[1].tahun.toString();
          final String th3 = isitpt[2].tahun.toString();
          final String th4 = isitpt[3].tahun.toString();
          final String th5 = isitpt[4].tahun.toString();

          final List<String> yearLabels = [th1, th2, th3, th4, th5];

          final List<double> lkValues = [
            _num(isitpt[0].lk),
            _num(isitpt[1].lk),
            _num(isitpt[2].lk),
            _num(isitpt[3].lk),
            _num(isitpt[4].lk),
          ];

          final List<double> prValues = [
            _num(isitpt[0].pr),
            _num(isitpt[1].pr),
            _num(isitpt[2].pr),
            _num(isitpt[3].pr),
            _num(isitpt[4].pr),
          ];

          final List<double> lkPrValues = [
            _num(isitpt[0].lk_pr),
            _num(isitpt[1].lk_pr),
            _num(isitpt[2].lk_pr),
            _num(isitpt[3].lk_pr),
            _num(isitpt[4].lk_pr),
          ];

          final List<TptRowData> rows = [
            TptRowData(jenisKelamin: 'Laki-Laki', valuesByYear: lkValues),
            TptRowData(jenisKelamin: 'Perempuan', valuesByYear: prValues),
            TptRowData(
              jenisKelamin: 'Lk + Pr',
              valuesByYear: lkPrValues,
              isTotal: true,
            ),
          ];

          final String cleanStart = _cleanYear(th1);
          final String cleanEnd = _cleanYear(th5);
          final String yearSuffix =
              cleanStart.isNotEmpty && cleanEnd.isNotEmpty
                  ? '${cleanStart}_$cleanEnd'
                  : (cleanEnd.isNotEmpty ? cleanEnd : cleanStart);
          final String exportFileName = yearSuffix.isNotEmpty
              ? 'tpt_kab_cilacap_$yearSuffix'
              : 'tpt_kab_cilacap';

          final List<_ChartData> chartData = List.generate(
            5,
            (i) => _ChartData(
              yearLabels[i],
              lkValues[i],
              prValues[i],
              lkPrValues[i],
            ),
          );

          final Map<String, Object? Function(TptRowData)> valueProviders = {
            'jenis_kelamin': (d) => d.jenisKelamin,
            for (int i = 0; i < yearLabels.length; i++)
              'tahun_$i': (d) =>
                  i < d.valuesByYear.length ? d.valuesByYear[i] : 0.0,
          };

          return ListView(
            padding: const EdgeInsets.only(top: 6, bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 8,
                ),
                child: Text(
                  "Tingkat Pengangguran Terbuka (TPT) di Kabupaten Cilacap Menurut Jenis Kelamin, $th1-$th5",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<TptRowData>(
                  items: rows,
                  isLoading:
                      snapshot.connectionState == ConnectionState.waiting,
                  layoutMode: TableLayoutMode.table,
                  fillHeight: true,
                  showPagination: false,
                  showSelection: false,
                  showSearch: false,
                  showPrint: false,
                  showExport: true,
                  density: TableDensity.compact,
                  exportOptions: TableExportOptions(
                    fileName: exportFileName,
                    includeTotals: false,
                    onExport: (format, bytes, exportedFileName) async {
                      await _showExportDestinationSheet(
                        scaffoldContext,
                        bytes,
                        exportedFileName,
                      );
                    },
                  ),
                  theme:
                      AdaptiveTableTheme.light(
                        scaffoldContext,
                        accentColor: _bluePrimary,
                      ).copyWith(
                        headerBackgroundColor: _bluePrimary,
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                  columns: [
                    AdaptiveTableColumn<TptRowData>(
                      id: 'jenis_kelamin',
                      title: 'Jenis Kelamin',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Jenis\nKelamin'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.jenisKelamin, isNumeric: false),
                    ),
                    for (int i = 0; i < yearLabels.length; i++)
                      _yearCol('tahun_$i', yearLabels[i], i),
                  ],
                  valueProviders: valueProviders,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 9, right: 9, bottom: 6),
                child: Text(
                  " Sumber Data : Survei Angkatan Kerja Nasional",
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.normal),
                ),
              ),
              SizedBox(
                height: screenHeight * 0.60,
                width: screenWidth,
                child: SfCartesianChart(
                  title: ChartTitle(
                    text:
                        'Tingkat Pengangguran Terbuka (TPT) di Kabupaten Cilacap Menurut Jenis Kelamin, $th1-$th5',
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
                    maximum: 20,
                    interval: 5,
                  ),
                  tooltipBehavior: _tooltip,
                  series: <CartesianSeries>[
                    ColumnSeries<_ChartData, String>(
                      dataSource: chartData,
                      xValueMapper: (_ChartData d, _) => d.x,
                      yValueMapper: (_ChartData d, _) => d.y,
                      dataLabelSettings: const DataLabelSettings(
                        isVisible: false,
                        textStyle: TextStyle(fontSize: 10),
                      ),
                      name: 'TPT Laki-Laki',
                      color: const Color.fromARGB(255, 206, 196, 56),
                    ),
                    ColumnSeries<_ChartData, String>(
                      dataSource: chartData,
                      xValueMapper: (_ChartData d, _) => d.x,
                      yValueMapper: (_ChartData d, _) => d.y1,
                      dataLabelSettings: const DataLabelSettings(
                        isVisible: false,
                        textStyle: TextStyle(fontSize: 10),
                      ),
                      name: 'TPT Perempuan',
                      color: const Color.fromARGB(255, 170, 240, 80),
                    ),
                    LineSeries<_ChartData, String>(
                      dataSource: chartData,
                      xValueMapper: (_ChartData d, _) => d.x,
                      yValueMapper: (_ChartData d, _) => d.y2,
                      markerSettings: const MarkerSettings(
                        isVisible: true,
                        shape: DataMarkerType.diamond,
                      ),
                      dataLabelSettings: const DataLabelSettings(
                        isVisible: true,
                        textStyle: TextStyle(fontSize: 10),
                      ),
                      width: 3,
                      name: 'TPT Lk+Pr',
                      color: const Color.fromARGB(255, 192, 47, 22),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChartData {
  _ChartData(this.x, this.y, this.y1, this.y2);
  final String x;
  final double? y;
  final double? y1;
  final double? y2;
}