// ignore_for_file: camel_case_types, library_private_types_in_public_api

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/homescreen_menu/inflasi/grafik_inflasi/body_grafik_inflasi_series.dart';
import 'package:bps_cilacap/restAPI/repository_series_inflasi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _SeriesInflasiRowData {
  final String bulan;
  final String ihk;
  final String mToM;
  final String yToD;
  final String yOnY;

  const _SeriesInflasiRowData({
    required this.bulan,
    required this.ihk,
    required this.mToM,
    required this.yToD,
    required this.yOnY,
  });
}

class SeriesInflasiC extends StatefulWidget {
  const SeriesInflasiC({super.key});

  @override
  State<SeriesInflasiC> createState() => _SeriesInflasiCState();
}

class _SeriesInflasiCState extends State<SeriesInflasiC> {
  final RepositorySeriesInflasi repositorySeriesInflasi =
      RepositorySeriesInflasi();
  late final Future<dynamic> _futureData = repositorySeriesInflasi.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 135.0;
  static const double _numColWidth = 92.0;
  static const double _headerRowHeight = 25.0;
  static const double _tableContainerHeight = 425.0;
  static const int _startIndex = 24; // Row 25 (0-based)
  static const int _rowCount = 12; // 12 rows -> indices 24..35

  String _formatTwoDecimals(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) return raw;
    return parsed.toStringAsFixed(2);
  }

  String _readField(dynamic item, String key) {
    if (item == null) return '';
    if (item is Map) {
      return (item[key] ?? '').toString().trim();
    }
    try {
      final d = item as dynamic;
      switch (key) {
        case 'bulan':
          return (d.bulan ?? '').toString().trim();
        case 'tahun':
          return (d.tahun ?? '').toString().trim();
        case 'periode':
          return (d.periode ?? '').toString().trim();
        case 'ihk':
          return (d.ihk ?? '').toString().trim();
        case 'inflasi':
          return (d.inflasi ?? '').toString().trim();
        case 'yod':
          return (d.yod ?? '').toString().trim();
        case 'yoy':
          return (d.yoy ?? '').toString().trim();
        default:
          return '';
      }
    } catch (_) {
      return '';
    }
  }

  String _extractYearSuffix(List rawList) {
    if (rawList.length <= _startIndex) return '';
    final item = rawList[_startIndex];
    final tahun = _readField(item, 'tahun');
    final periode = _readField(item, 'periode');
    final bulan = _readField(item, 'bulan');
    final match = RegExp(r'(19|20)\d{2}').firstMatch('$tahun $periode $bulan');
    if (match != null) {
      return match.group(0)!;
    }
    return '';
  }

  List<_SeriesInflasiRowData> _mapRows(List rawList) {
    final slice = rawList.skip(_startIndex).take(_rowCount).toList();

    return slice.map((item) {
      return _SeriesInflasiRowData(
        bulan: _readField(item, 'bulan'),
        ihk: _formatTwoDecimals(_readField(item, 'ihk')),
        mToM: _formatTwoDecimals(_readField(item, 'inflasi')),
        yToD: _formatTwoDecimals(_readField(item, 'yod')),
        yOnY: _formatTwoDecimals(_readField(item, 'yoy')),
      );
    }).toList();
  }

  /// Menampilkan pilihan tujuan ekspor: Simpan ke HP atau Bagikan (Drive, Email, WA, dll.)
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
                    child: Icon(Icons.download_rounded, color: _bluePrimary),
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
                    child: Icon(Icons.share_rounded, color: _bluePrimary),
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

  /// Opsi 1: Simpan langsung ke Internal Storage HP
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

  /// Opsi 2: Buka Share Sheet sistem (Google Drive, Gmail/Email, WhatsApp, dll.)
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
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 11.5,
          height: 1.1,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _dataCell(String text, {required bool isNumeric}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Align(
        alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(
          text,
          maxLines: isNumeric ? 1 : null,
          softWrap: !isNumeric,
          overflow: TextOverflow.visible,
          style: const TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 12.5,
            height: 1.1,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  AdaptiveTableColumn<_SeriesInflasiRowData> _textCol(
    String id,
    String headerTitle,
    String exportTitle,
    String Function(_SeriesInflasiRowData) getter, {
    required bool isNumeric,
    required double width,
    ColumnPin pin = ColumnPin.none,
  }) {
    return AdaptiveTableColumn<_SeriesInflasiRowData>(
      id: id,
      title: exportTitle,
      width: width,
      pin: pin,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _headerCell(headerTitle),
      valueFormatter: (v) => (v ?? '').toString(),
      cellBuilder: (_, row) => _dataCell(getter(row), isNumeric: isNumeric),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder<dynamic>(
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

          if (rows.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final String yearSuffix = _extractYearSuffix(rawList);
          final String fileName = yearSuffix.isNotEmpty
              ? 'series_inflasi_$yearSuffix'
              : 'series_inflasi';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_SeriesInflasiRowData>(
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
                        cardMargin: EdgeInsets.zero,
                        headerBackgroundColor: _bluePrimary,
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                  columns: [
                    _textCol(
                      'bulan',
                      'Bulan',
                      'Bulan',
                      (r) => r.bulan,
                      isNumeric: false,
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                    ),
                    _textCol(
                      'ihk',
                      'IHK',
                      'IHK',
                      (r) => r.ihk,
                      isNumeric: true,
                      width: _numColWidth,
                    ),
                    _textCol(
                      'm_to_m',
                      'Inflasi\nM to M',
                      'Inflasi M to M',
                      (r) => r.mToM,
                      isNumeric: true,
                      width: _numColWidth,
                    ),
                    _textCol(
                      'y_to_d',
                      'Inflasi\nY to D',
                      'Inflasi Y to D',
                      (r) => r.yToD,
                      isNumeric: true,
                      width: _numColWidth,
                    ),
                    _textCol(
                      'y_on_y',
                      'Inflasi\nY on Y',
                      'Inflasi Y on Y',
                      (r) => r.yOnY,
                      isNumeric: true,
                      width: _numColWidth,
                    ),
                  ],
                  valueProviders: {
                    'bulan': (d) => d.bulan,
                    'ihk': (d) => d.ihk,
                    'm_to_m': (d) => d.mToM,
                    'y_to_d': (d) => d.yToD,
                    'y_on_y': (d) => d.yOnY,
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 6, right: 6, bottom: 8),
                child: Text(
                  'Sumber Data : BPS, diolah dari berbagai sumber.',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 6, right: 6, bottom: 72),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan:',
                      style: TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.normal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tahun 2022 dan 2023 menggunakan tahun dasar 2018\n'
                      'Tahun 2024- saat ini menggunakan tahun dasar 2022',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            CustomPageRoute(
              child: const BodyGrafikInflasiSeries(),
              direction: AxisDirection.left,
            ),
          );
        },
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        mini: true,
        child: const Icon(Icons.line_axis),
      ),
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
