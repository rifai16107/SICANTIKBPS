// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_bkn_angkatan_kerja.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class BknRowData {
  final String jenisKegiatan;
  final double lk, pr, jml;
  final bool isBold, isTotalUsiaKerja, isIndented;

  const BknRowData({
    required this.jenisKegiatan,
    required this.lk,
    required this.pr,
    required this.jml,
    this.isBold = false,
    this.isTotalUsiaKerja = false,
    this.isIndented = false,
  });
}

class _ChartData {
  _ChartData(this.x, this.y);

  final String x;
  final double y;
}

class IsiBakD extends StatefulWidget {
  const IsiBakD({super.key});

  @override
  State<IsiBakD> createState() => _IsiBakDState();
}

class _IsiBakDState extends State<IsiBakD> {
  late final Future<dynamic> _futureData = RepositoryBknAngkatanKerja()
      .getData();
  late final TooltipBehavior _tooltip = TooltipBehavior(enable: true);

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 190.0;
  static const double _genderColWidth = 90.0;
  static const double _jmlColWidth = 110.0;
  static const double _horizontalBleed = 24.0;
  static const double _regularRowHeight = 22.0;
  static const double _headerLikeRowHeight = 28.0;
  static const double _colGapFillBleed = 20.0;

  List _normalizeList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      for (final key in ['data', 'items', 'result', 'results']) {
        if (raw[key] is List) return raw[key] as List;
      }
    }
    return const [];
  }

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  dynamic _field(dynamic item, String key) {
    if (item == null) return null;
    if (item is Map) return item[key];
    switch (key) {
      case 'tahun':
        return (item as dynamic).tahun;
      case 'angkatan_kerja':
        return (item as dynamic).angkatan_kerja;
      case 'bekerja':
        return (item as dynamic).bekerja;
      case 'pengangguran':
        return (item as dynamic).pengangguran;
      case 'bkn_angkatan_kerja':
        return (item as dynamic).bkn_angkatan_kerja;
      case 'sekolah':
        return (item as dynamic).sekolah;
      case 'urus_ruta':
        return (item as dynamic).urus_ruta;
      case 'lainnya':
        return (item as dynamic).lainnya;
      case 'jumlah':
        return (item as dynamic).jumlah;
      default:
        return null;
    }
  }

  String _fmt(double? v) => Format.convertTo((v ?? 0.0).round(), 0);

  Uint8List _normalizeExportBytes(
    dynamic format,
    Uint8List bytes,
    String exportedFileName,
  ) {
    final name = exportedFileName.toLowerCase();
    final fmtStr = format.toString().toLowerCase();
    final isWord =
        name.endsWith('.doc') ||
        name.endsWith('.docx') ||
        fmtStr.contains('word') ||
        fmtStr.contains('doc');
    if (isWord) return bytes;

    final isCsv = name.endsWith('.csv') || fmtStr.contains('csv');
    final isExcel =
        name.endsWith('.xlsx') ||
        name.endsWith('.xls') ||
        fmtStr.contains('excel') ||
        fmtStr.contains('xlsx');

    if (!isCsv && !isExcel) return bytes;

    if (isCsv) {
      final rawText = utf8.decode(bytes, allowMalformed: true);
      final numPattern = RegExp(r'(?<![A-Za-z0-9_])-?\d+\.\d+');
      final cleaned = rawText.replaceAllMapped(numPattern, (m) {
        final parsed = double.tryParse(m.group(0)!);
        return parsed == null ? m.group(0)! : parsed.round().toString();
      });
      return Uint8List.fromList(utf8.encode(cleaned));
    }

    return bytes;
  }

  String _extractYear(List rawList) {
    for (final idx in [1, 6, 3, 0]) {
      if (rawList.length > idx) {
        final raw = _field(rawList[idx], 'tahun')?.toString().trim() ?? '';
        final match = RegExp(r'(19|20)\d{2}').firstMatch(raw);
        if (match != null) return match.group(0)!;
        final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length >= 4) return digits.substring(0, 4);
      }
    }
    return '';
  }

  List<BknRowData> _mapRows(List rawList) {
    if (rawList.length <= 6) return [];
    final lk = rawList[1];
    final pr = rawList[6];
    final bakLkFallback = rawList.length > 1 ? rawList[1] : lk;

    final akLk = _num(_field(lk, 'angkatan_kerja'));
    final akPr = _num(_field(pr, 'angkatan_kerja'));
    final bkjLk = _num(_field(lk, 'bekerja'));
    final bkjPr = _num(_field(pr, 'bekerja'));
    final pgrLk = _num(_field(lk, 'pengangguran'));
    final pgrPr = _num(_field(pr, 'pengangguran'));

    final rawBakLk = _field(lk, 'bkn_angkatan_kerja');
    final bakLk = rawBakLk != null
        ? _num(rawBakLk)
        : _num(_field(bakLkFallback, 'bkn_angkatan_kerja'));
    final bakPr = _num(_field(pr, 'bkn_angkatan_kerja'));

    final sklLk = _num(_field(lk, 'sekolah'));
    final sklPr = _num(_field(pr, 'sekolah'));
    final rutaLk = _num(_field(lk, 'urus_ruta'));
    final rutaPr = _num(_field(pr, 'urus_ruta'));
    final lainLk = _num(_field(lk, 'lainnya'));
    final lainPr = _num(_field(pr, 'lainnya'));

    final rawJmlLk = _field(lk, 'jumlah');
    final rawJmlPr = _field(pr, 'jumlah');
    final jumlahLk = rawJmlLk != null ? _num(rawJmlLk) : (akLk + bakLk);
    final jumlahPr = rawJmlPr != null ? _num(rawJmlPr) : (akPr + bakPr);

    return [
      BknRowData(
        jenisKegiatan: 'Angkatan Kerja',
        lk: akLk,
        pr: akPr,
        jml: akLk + akPr,
        isBold: true,
      ),
      BknRowData(
        jenisKegiatan: '- Bekerja',
        lk: bkjLk,
        pr: bkjPr,
        jml: bkjLk + bkjPr,
        isIndented: true,
      ),
      BknRowData(
        jenisKegiatan: '- Pengangguran Terbuka',
        lk: pgrLk,
        pr: pgrPr,
        jml: pgrLk + pgrPr,
        isIndented: true,
      ),
      BknRowData(
        jenisKegiatan: 'Bukan Angkatan Kerja',
        lk: bakLk,
        pr: bakPr,
        jml: bakLk + bakPr,
        isBold: true,
      ),
      BknRowData(
        jenisKegiatan: '- Sekolah',
        lk: sklLk,
        pr: sklPr,
        jml: sklLk + sklPr,
        isIndented: true,
      ),
      BknRowData(
        jenisKegiatan: '- Mengurus Rumah Tangga',
        lk: rutaLk,
        pr: rutaPr,
        jml: rutaLk + rutaPr,
        isIndented: true,
      ),
      BknRowData(
        jenisKegiatan: '- Lainnya',
        lk: lainLk,
        pr: lainPr,
        jml: lainLk + lainPr,
        isIndented: true,
      ),
      BknRowData(
        jenisKegiatan: 'Penduduk Usia Kerja',
        lk: jumlahLk,
        pr: jumlahPr,
        jml: jumlahLk + jumlahPr,
        isBold: true,
        isTotalUsiaKerja: true,
      ),
    ];
  }

  List<_ChartData> _mapChartData(List rawList) {
    if (rawList.length <= 6) return [];
    final lk = rawList[1];
    final pr = rawList[6];

    final jmlBekerja =
        _num(_field(pr, 'bekerja')) + _num(_field(lk, 'bekerja'));
    final jmlPenganggur =
        _num(_field(pr, 'pengangguran')) + _num(_field(lk, 'pengangguran'));
    final jmlSekolah =
        _num(_field(pr, 'sekolah')) + _num(_field(lk, 'sekolah'));
    final jmlRuta =
        _num(_field(pr, 'urus_ruta')) + _num(_field(lk, 'urus_ruta'));
    final jmlLainnya =
        _num(_field(pr, 'lainnya')) + _num(_field(lk, 'lainnya'));

    return [
      _ChartData('Bekerja', jmlBekerja / 1000),
      _ChartData('Pengangguran Terbuka', jmlPenganggur / 1000),
      _ChartData('Sekolah', jmlSekolah / 1000),
      _ChartData('Urus Rumah Tangga', jmlRuta / 1000),
      _ChartData('Lainnya', jmlLainnya / 1000),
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
        if (!status.isGranted && !status.isPermanentlyDenied) {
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
      await File(filePath).writeAsBytes(bytes, flush: true);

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

  Widget _headerCell(String title, {bool isNumeric = false}) => SizedBox(
    height: _headerLikeRowHeight,
    child: Align(
      alignment: isNumeric ? Alignment.centerRight : Alignment.center,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: isNumeric ? 6 : 2),
        child: Text(
          title,
          textAlign: isNumeric ? TextAlign.right : TextAlign.center,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.0,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );

  Widget _dataCell(BknRowData row, String text, {required bool isNumeric}) {
    final bool isHeaderStyle = row.isTotalUsiaKerja;
    final double cellHeight = isHeaderStyle
        ? _headerLikeRowHeight
        : _regularRowHeight;

    final Widget textChild = Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontWeight: (row.isBold || isHeaderStyle)
            ? FontWeight.bold
            : FontWeight.normal,
        fontSize: isHeaderStyle ? 13.0 : 12.5,
        color: isHeaderStyle ? Colors.white : Colors.black,
      ),
    );

    final Widget alignedChild = Align(
      alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: isNumeric
            ? const EdgeInsets.symmetric(horizontal: 6)
            : EdgeInsets.only(left: row.isIndented ? 10 : 6, right: 6),
        child: textChild,
      ),
    );

    if (!isHeaderStyle) {
      return SizedBox(height: cellHeight, child: alignedChild);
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
          alignedChild,
        ],
      ),
    );
  }

  AdaptiveTableColumn<BknRowData> _numCol(
    String id,
    String title,
    double width,
    double Function(BknRowData) getter,
  ) {
    return AdaptiveTableColumn<BknRowData>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.end,
      headerBuilder: (_) => _headerCell(title, isNumeric: true),
      valueFormatter: (v) => _fmt(v as double?),
      cellBuilder: (_, row) =>
          _dataCell(row, _fmt(getter(row)), isNumeric: true),
    );
  }

  Widget _buildChartSection(
    List<_ChartData> chartData,
    String year,
    double screenHeight,
    double screenWidth,
  ) {
    final double maxVal = chartData.isEmpty
        ? 1100.0
        : chartData.map((d) => d.y).reduce((a, b) => a > b ? a : b);
    final double yMax = ((maxVal * 1.2) / 200.0).ceil() * 200.0;
    final double chartHeight = (screenHeight * 0.42).clamp(260.0, 340.0);

    return Card(
      margin: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 12, 6),
        child: SizedBox(
          height: chartHeight,
          width: screenWidth,
          child: SfCartesianChart(
            key: ValueKey('bkn_chart_${year}_${chartData.length}'),
            margin: const EdgeInsets.fromLTRB(4, 4, 8, 4),
            title: ChartTitle(
              text:
                  'Penduduk Usia Kerja Menurut Kegiatan Utama di Kabupaten Cilacap${year.isNotEmpty ? ' ($year)' : ''}',
              alignment: ChartAlignment.center,
              textStyle: const TextStyle(
                color: Color.fromARGB(255, 10, 10, 10),
                fontFamily: 'Roboto',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.bold,
                fontSize: 11.5,
              ),
            ),
            primaryXAxis: const CategoryAxis(
              labelStyle: TextStyle(fontSize: 10.5),
            ),
            legend: const Legend(
              isVisible: true,
              position: LegendPosition.bottom,
              overflowMode: LegendItemOverflowMode.scroll,
              textStyle: TextStyle(fontSize: 11),
            ),
            primaryYAxis: NumericAxis(
              axisLabelFormatter: (AxisLabelRenderDetails args) {
                return ChartAxisLabel('${args.text}K', args.textStyle);
              },
              numberFormat: NumberFormat.decimalPattern('vi_VN'),
              majorGridLines: const MajorGridLines(width: 0),
              minimum: 0,
              maximum: yMax < 200 ? 200 : yMax,
              interval: 200,
              labelStyle: const TextStyle(fontSize: 10.5),
            ),
            tooltipBehavior: _tooltip,
            series: <CartesianSeries>[
              BarSeries<_ChartData, String>(
                dataSource: chartData,
                xValueMapper: (_ChartData d, _) => d.x,
                yValueMapper: (_ChartData d, _) => d.y,
                dataLabelSettings: const DataLabelSettings(
                  isVisible: true,
                  labelAlignment: ChartDataLabelAlignment.outer,
                  textStyle: TextStyle(fontSize: 10),
                ),
                name: 'Penduduk Usia 15+',
                color: const Color.fromARGB(255, 6, 103, 230),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenHeight =
        mediaQuery.size.height -
        mediaQuery.padding.top -
        mediaQuery.padding.bottom;
    final screenWidth = mediaQuery.size.width;

    return Scaffold(
      body: FutureBuilder(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final rawList = _normalizeList(snapshot.data);
          final rows = _mapRows(rawList);
          final chartData = _mapChartData(rawList);
          final year = _extractYear(rawList);
          final fileName = year.isNotEmpty
              ? 'angkatan_kerja_dan_BAK_kabkot_$year'
              : 'angkatan_kerja_dan_BAK_kabkot';

          if (rows.isEmpty) {
            return Center(
              child: Text(
                rawList.isEmpty
                    ? 'Data kosong atau format response bukan List.'
                    : 'Jumlah data (${rawList.length}) kurang dari 10.',
                textAlign: TextAlign.center,
              ),
            );
          }

          final double tableHeight =
              (rows.length * _regularRowHeight + _headerLikeRowHeight + 263.0)
                  .clamp(448.0, 600.0);

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              primary: false,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: mediaQuery.viewPadding.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: tableHeight,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final double tableWidth =
                            constraints.maxWidth + _horizontalBleed;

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
                              child: AdaptiveTableLayout<BknRowData>(
                                items: rows,
                                isLoading:
                                    snapshot.connectionState ==
                                    ConnectionState.waiting,
                                layoutMode: TableLayoutMode.table,
                                fillHeight: false,
                                showPagination: false,
                                showSelection: false,
                                showSearch: false,
                                showPrint: false,
                                showExport: true,
                                density: TableDensity.compact,
                                exportOptions: TableExportOptions(
                                  fileName: fileName,
                                  includeTotals: false,
                                  onExport:
                                      (format, bytes, exportedFileName) async {
                                        final normalizedBytes =
                                            _normalizeExportBytes(
                                              format,
                                              bytes,
                                              exportedFileName,
                                            );
                                        await _showExportDestinationSheet(
                                          scaffoldContext,
                                          normalizedBytes,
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
                                      rowBackgroundColor: const Color(
                                        0xFFF5FAFF,
                                      ),
                                      alternateRowBackgroundColor: const Color(
                                        0xFFE3F2FD,
                                      ),
                                      useAlternateRows: true,
                                    ),
                                columns: [
                                  AdaptiveTableColumn<BknRowData>(
                                    id: 'jenis_kegiatan',
                                    title: 'Jenis Kegiatan',
                                    width: _firstColWidth,
                                    pin: ColumnPin.start,
                                    alignment: TableColumnAlignment.center,
                                    headerBuilder: (_) =>
                                        _headerCell('Jenis Kegiatan'),
                                    cellBuilder: (_, row) => _dataCell(
                                      row,
                                      row.jenisKegiatan,
                                      isNumeric: false,
                                    ),
                                  ),
                                  _numCol(
                                    'lk',
                                    'Lk',
                                    _genderColWidth,
                                    (r) => r.lk,
                                  ),
                                  _numCol(
                                    'pr',
                                    'Pr',
                                    _genderColWidth,
                                    (r) => r.pr,
                                  ),
                                  _numCol(
                                    'jml',
                                    'Lk+Pr',
                                    _jmlColWidth,
                                    (r) => r.lk + r.pr,
                                  ),
                                ],
                                valueProviders: {
                                  'jenis_kegiatan': (d) => d.jenisKegiatan,
                                  'lk': (d) => d.lk.roundToDouble(),
                                  'pr': (d) => d.pr.roundToDouble(),
                                  'jml': (d) => d.jml.roundToDouble(),
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(
                      top: 6,
                      left: 9,
                      right: 9,
                      bottom: 4,
                    ),
                    child: Text(
                      'Sumber Data : Survei Angkatan Kerja Nasional',
                      style: TextStyle(fontSize: 11, color: Colors.black),
                    ),
                  ),
                  _buildChartSection(
                    chartData,
                    year,
                    screenHeight,
                    screenWidth,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}