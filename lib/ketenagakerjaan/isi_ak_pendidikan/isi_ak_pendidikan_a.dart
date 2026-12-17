// ignore_for_file: file_names, camel_case_types

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/restAPI/repository_penduduk_pendidikan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class PendudukPendidikanRowData {
  final String tingkatPendidikan;
  final double lk, pr, lkPr;
  final bool isTotal;

  const PendudukPendidikanRowData({
    required this.tingkatPendidikan,
    required this.lk,
    required this.pr,
    required this.lkPr,
    this.isTotal = false,
  });
}

class IsiAkPendidikanA extends StatefulWidget {
  const IsiAkPendidikanA({super.key});

  @override
  State<IsiAkPendidikanA> createState() => _IsiAkPendidikanAState();
}

enum LegendShape { circle, rectangle }

class _IsiAkPendidikanAState extends State<IsiAkPendidikanA> {
  late final Future<dynamic> _futureData =
      RepositoryPendudukPendidikan().getData();
  late final TooltipBehavior _tooltip = TooltipBehavior(enable: true);

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 150.0;
  static const double _numColWidth = 100.0;
  static const double _headerRowHeight = 35.0;
  static const double _regularRowHeight = 16.0;
  static const double _totalRowHeight = 30.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 335.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => (v ?? 0.0).toStringAsFixed(2);

  String _extractYear(List rawList) {
    if (rawList.length <= 14) return '';
    final item = rawList[14];
    final raw =
        (item is Map ? item['tahun'] : (item as dynamic).tahun)
            ?.toString()
            .trim() ??
        '';
    final match = RegExp(r'(19|20)\d{2}').firstMatch(raw);
    if (match != null) return match.group(0)!;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 4 ? digits.substring(0, 4) : raw;
  }

  List<PendudukPendidikanRowData> _mapRows(List rawList) {
    if (rawList.length <= 14) return [];
    final lkItem = rawList[4];
    final prItem = rawList[9];
    final totalItem = rawList[14];

    final sdLk = _num(lkItem.sd);
    final smpLk = _num(lkItem.smp);
    final smaLk = _num(lkItem.sma);
    final ptLk = _num(lkItem.perguruan_tinggi);
    final sumLk = _num(lkItem.jumlah);

    final sdPr = _num(prItem.sd);
    final smpPr = _num(prItem.smp);
    final smaPr = _num(prItem.sma);
    final ptPr = _num(prItem.perguruan_tinggi);
    final sumPr = _num(prItem.jumlah);

    final sdLkPr = _num(totalItem.sd);
    final smpLkPr = _num(totalItem.smp);
    final smaLkPr = _num(totalItem.sma);
    final ptLkPr = _num(totalItem.perguruan_tinggi);
    final sumLkPr = _num(totalItem.jumlah);

    return [
      PendudukPendidikanRowData(
        tingkatPendidikan: 'SD Ke Bawah',
        lk: sdLk,
        pr: sdPr,
        lkPr: sdLkPr,
      ),
      PendudukPendidikanRowData(
        tingkatPendidikan: 'SLTP',
        lk: smpLk,
        pr: smpPr,
        lkPr: smpLkPr,
      ),
      PendudukPendidikanRowData(
        tingkatPendidikan: 'SMA/SMK',
        lk: smaLk,
        pr: smaPr,
        lkPr: smaLkPr,
      ),
      PendudukPendidikanRowData(
        tingkatPendidikan: 'Akademi/PT',
        lk: ptLk,
        pr: ptPr,
        lkPr: ptLkPr,
      ),
      PendudukPendidikanRowData(
        tingkatPendidikan: 'Total',
        lk: sumLk,
        pr: sumPr,
        lkPr: sumLkPr,
        isTotal: true,
      ),
    ];
  }

  List<_ChartData> _mapChartData(List rawList) {
    if (rawList.length <= 14) return const [];
    final totalItem = rawList[14];
    return [
      _ChartData(
        'SD Ke Bawah',
        _num(totalItem.sd),
        const Color.fromRGBO(9, 0, 136, 1),
      ),
      _ChartData(
        'SMP',
        _num(totalItem.smp),
        const Color.fromRGBO(255, 189, 57, 1),
      ),
      _ChartData(
        'SMA/SMK',
        _num(totalItem.sma),
        const Color.fromARGB(255, 38, 204, 60),
      ),
      _ChartData(
        'Akademi/PT',
        _num(totalItem.perguruan_tinggi),
        const Color.fromARGB(255, 224, 24, 24),
      ),
    ];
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
    PendudukPendidikanRowData row,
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

  AdaptiveTableColumn<PendudukPendidikanRowData> _numCol(
    String id,
    String title,
    double Function(PendudukPendidikanRowData) getter,
  ) {
    return AdaptiveTableColumn<PendudukPendidikanRowData>(
      id: id,
      title: title,
      width: _numColWidth,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _headerCell(title),
      valueFormatter: (v) => _fmt(v as double?),
      cellBuilder: (_, row) =>
          _dataCell(row, _fmt(getter(row)), isNumeric: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Database Error'));
          }
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final rawList = snapshot.data is List ? snapshot.data as List : [];
          final rows = _mapRows(rawList);
          final chartData = _mapChartData(rawList);
          final year = _extractYear(rawList);
          final fileName = year.isNotEmpty
              ? 'penduduk_bekerja_pendidikan_$year'
              : 'penduduk_bekerja_pendidikan';

          if (rows.isEmpty) {
            return Center(
              child: Text(
                rawList.isEmpty
                    ? 'Data kosong atau format response bukan List.'
                    : 'Jumlah data (${rawList.length}) kurang dari 15.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(top: 0, bottom: 15),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<PendudukPendidikanRowData>(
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
                    fileName: fileName,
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
                    AdaptiveTableColumn<PendudukPendidikanRowData>(
                      id: 'tingkat_pendidikan',
                      title: 'Tingkat Pendidikan',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Tingkat\nPendidikan'),
                      cellBuilder: (_, row) => _dataCell(
                        row,
                        row.tingkatPendidikan,
                        isNumeric: false,
                      ),
                    ),
                    _numCol('lk', 'Lk', (r) => r.lk),
                    _numCol('pr', 'Pr', (r) => r.pr),
                    _numCol('lk_pr', 'Lk+Pr', (r) => r.lkPr),
                  ],
                  valueProviders: {
                    'tingkat_pendidikan': (d) => d.tingkatPendidikan,
                    'lk': (d) => d.lk,
                    'pr': (d) => d.pr,
                    'lk_pr': (d) => d.lkPr,
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 9, right: 9, bottom: 6),
                child: Text(
                  'Sumber Data : Survei Angkatan Kerja Nasional',
                  style: TextStyle(fontSize: 11, color: Colors.black),
                ),
              ),
              SizedBox(
                width: screenWidth,
                child: SfCircularChart(
                  title: ChartTitle(
                    text:
                        'Persentase Penduduk yang Bekerja Menurut Tingkat Pendidikan di Kabupaten Cilacap',
                    alignment: ChartAlignment.center,
                    textStyle: const TextStyle(
                      color: Color.fromARGB(255, 10, 10, 10),
                      fontFamily: 'Roboto',
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  tooltipBehavior: _tooltip,
                  legend: Legend(
                    position: LegendPosition.right,
                    isVisible: true,
                    textStyle: const TextStyle(fontSize: 11),
                    overflowMode: LegendItemOverflowMode.wrap,
                    title: LegendTitle(
                      text: '',
                      textStyle: const TextStyle(
                        color: Color.fromARGB(255, 12, 12, 12),
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  series: <CircularSeries>[
                    DoughnutSeries<_ChartData, String>(
                      dataSource: chartData,
                      xValueMapper: (_ChartData d, _) => d.x,
                      yValueMapper: (_ChartData d, _) => d.y,
                      pointColorMapper: (_ChartData d, _) => d.color,
                      radius: '90%',
                      innerRadius: '35%',
                      dataLabelSettings: const DataLabelSettings(
                        isVisible: true,
                        labelPosition: ChartDataLabelPosition.inside,
                        useSeriesColor: true,
                        connectorLineSettings: ConnectorLineSettings(
                          type: ConnectorType.curve,
                        ),
                      ),
                      explode: true,
                      explodeIndex: 0,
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
  _ChartData(this.x, this.y, this.color);

  final String x;
  final double y;
  final Color color;
}