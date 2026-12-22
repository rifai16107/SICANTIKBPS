// ignore_for_file: camel_case_types, library_private_types_in_public_api

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/inflasi/grafik_inflasi/body_grafik_inflasi_kota.dart';
import 'package:bps_cilacap/restAPI/repository_inflasi_kota.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

enum _KotaRowStyle { normal, highlightOrange, highlightBlue, totalOrange }

class _InflasiKotaRowData {
  final String nama;
  final double mToM;
  final double yToD;
  final double yOnY;
  final _KotaRowStyle style;

  const _InflasiKotaRowData({
    required this.nama,
    required this.mToM,
    required this.yToD,
    required this.yOnY,
    this.style = _KotaRowStyle.normal,
  });
}

class InflasiKotaC extends StatefulWidget {
  const InflasiKotaC({super.key});

  @override
  State<InflasiKotaC> createState() => _InflasiKotaCState();
}

class _InflasiKotaCState extends State<InflasiKotaC> {
  final RepositoryInflasiKota repositoryInflasiKota = RepositoryInflasiKota();
  late final Future<dynamic> _futureData = repositoryInflasiKota.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 175.0;
  static const double _numColWidth = 95.0;
  static const double _headerRowHeight = 46.0;
  static const double _totalRowHeight = 28.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 440.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  dynamic _readField(dynamic item, String key) {
    if (item == null) return null;
    if (item is Map) return item[key];
    try {
      final d = item as dynamic;
      switch (key) {
        case 'nama':
          return d.nama;
        case 'mtom':
          return d.mtom;
        case 'ytod':
          return d.ytod;
        case 'ytoy':
          return d.ytoy;
        case 'bulan':
          return d.bulan;
        case 'tahun':
          return d.tahun;
        case 'periode':
          return d.periode;
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  String _formatNama(dynamic item, {required bool capitalize}) {
    final raw = (_readField(item, 'nama') ?? '').toString().trim();
    if (raw.isEmpty) return '';
    return capitalize ? raw.capitalize() : raw;
  }

  String _extractMonthYearSuffix(List rawList) {
    if (rawList.isEmpty) return '';
    final target = rawList.length > 16 ? rawList[16] : rawList.first;

    final rawBulan = (_readField(target, 'bulan') ?? '').toString().trim();
    final rawTahun = (_readField(target, 'tahun') ?? '').toString().trim();
    final rawPeriode = (_readField(target, 'periode') ?? '').toString().trim();

    String year = '';
    final yearSource = '$rawTahun $rawPeriode $rawBulan';
    final yearMatch = RegExp(r'(19|20)\d{2}').firstMatch(yearSource);
    if (yearMatch != null) {
      year = yearMatch.group(0)!;
    }

    String month = '';
    final monthText = '$rawBulan $rawPeriode'.toLowerCase();
    const bulanMap = <String, String>{
      'januari': 'januari',
      'jan': 'januari',
      'februari': 'februari',
      'feb': 'februari',
      'maret': 'maret',
      'mar': 'maret',
      'april': 'april',
      'apr': 'april',
      'mei': 'mei',
      'juni': 'juni',
      'jun': 'juni',
      'juli': 'juli',
      'jul': 'juli',
      'agustus': 'agustus',
      'agu': 'agustus',
      'september': 'september',
      'sep': 'september',
      'oktober': 'oktober',
      'okt': 'oktober',
      'november': 'november',
      'nov': 'november',
      'desember': 'desember',
      'des': 'desember',
    };

    for (final entry in bulanMap.entries) {
      if (monthText.contains(entry.key)) {
        month = entry.value;
        break;
      }
    }

    if (month.isEmpty) {
      final numMatch = RegExp(r'\b(0?[1-9]|1[0-2])\b').firstMatch(rawBulan);
      if (numMatch != null) {
        month = numMatch.group(0)!.padLeft(2, '0');
      }
    }

    return '$month$year'.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
  }

  List<_InflasiKotaRowData> _mapRows(List isiInflasiKota) {
    const specs = <({int index, bool capitalize, _KotaRowStyle style})>[
      (
        index: 16,
        capitalize: true,
        style: _KotaRowStyle.highlightOrange,
      ), // Cilacap
      (index: 17, capitalize: true, style: _KotaRowStyle.normal), // Purwokerto
      (index: 30, capitalize: true, style: _KotaRowStyle.normal), // Wonosobo
      (index: 31, capitalize: true, style: _KotaRowStyle.normal), // Wonogiri
      (index: 32, capitalize: true, style: _KotaRowStyle.normal), // Rembang
      (index: 18, capitalize: true, style: _KotaRowStyle.normal), // Kudus
      (index: 19, capitalize: false, style: _KotaRowStyle.normal), // Surakarta
      (index: 20, capitalize: false, style: _KotaRowStyle.normal), // Semarang
      (index: 21, capitalize: false, style: _KotaRowStyle.normal), // Tegal
      (
        index: 22,
        capitalize: false,
        style: _KotaRowStyle.highlightBlue,
      ), // Jateng
      (
        index: 23,
        capitalize: true,
        style: _KotaRowStyle.totalOrange,
      ), // Nasional
    ];

    final rows = <_InflasiKotaRowData>[];
    for (final spec in specs) {
      if (spec.index < 0 || spec.index >= isiInflasiKota.length) continue;
      final item = isiInflasiKota[spec.index];
      rows.add(
        _InflasiKotaRowData(
          nama: _formatNama(item, capitalize: spec.capitalize),
          mToM: _num(_readField(item, 'mtom')),
          yToD: _num(_readField(item, 'ytod')),
          yOnY: _num(_readField(item, 'ytoy')),
          style: spec.style,
        ),
      );
    }
    return rows;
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
          fontSize: 12.5,
          height: 1.1,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _dataCell(
    _InflasiKotaRowData row,
    String text, {
    required bool isNumeric,
  }) {
    Color textColor = Colors.black;
    FontWeight fontWeight = FontWeight.normal;
    double fontSize = 12.5;

    switch (row.style) {
      case _KotaRowStyle.normal:
        break;
      case _KotaRowStyle.highlightOrange:
        textColor = Colors.orange;
        fontWeight = FontWeight.bold;
        break;
      case _KotaRowStyle.highlightBlue:
        textColor = Colors.blue;
        fontWeight = FontWeight.bold;
        break;
      case _KotaRowStyle.totalOrange:
        textColor = Colors.white;
        fontWeight = FontWeight.bold;
        fontSize = 13.0;
        break;
    }

    final Widget textChild = Text(
      text,
      maxLines: isNumeric ? 1 : null,
      softWrap: !isNumeric,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontWeight: fontWeight,
        fontSize: fontSize,
        height: 1.05,
        color: textColor,
      ),
    );

    if (row.style != _KotaRowStyle.totalOrange) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Align(
          alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
          child: textChild,
        ),
      );
    }

    return SizedBox(
      height: _totalRowHeight,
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

  AdaptiveTableColumn<_InflasiKotaRowData> _numCol(
    String id,
    String headerTitle,
    String exportTitle,
    double Function(_InflasiKotaRowData) getter, {
    required int decimals,
  }) {
    return AdaptiveTableColumn<_InflasiKotaRowData>(
      id: id,
      title: exportTitle,
      width: _numColWidth,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _headerCell(headerTitle),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, decimals),
      cellBuilder: (_, row) => _dataCell(
        row,
        Format.convertTo(getter(row), decimals),
        isNumeric: true,
      ),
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

          final String monthYear = _extractMonthYearSuffix(rawList);
          final String fileName = monthYear.isNotEmpty
              ? 'inflasi_kota_$monthYear'
              : 'inflasi_kota';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_InflasiKotaRowData>(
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
                    AdaptiveTableColumn<_InflasiKotaRowData>(
                      id: 'nama',
                      title: 'Kota Inflasi',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Kota\nInflasi'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.nama, isNumeric: false),
                    ),
                    _numCol(
                      'mtom',
                      'M to M',
                      'M to M',
                      (r) => r.mToM,
                      decimals: 2,
                    ),
                    _numCol(
                      'ytod',
                      'Y to D',
                      'Y to D',
                      (r) => r.yToD,
                      decimals: 2,
                    ),
                    _numCol(
                      'yony',
                      'Y on Y',
                      'Y on Y',
                      (r) => r.yOnY,
                      decimals: 2,
                    ),
                  ],
                  valueProviders: {
                    'nama': (d) => d.nama,
                    'mtom': (d) => d.mToM,
                    'ytod': (d) => d.yToD,
                    'yony': (d) => d.yOnY,
                  },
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
                      'Tahun 2024 menggunakan tahun dasar 2022, tahun 2023 menggunakan tahun dasar 2018.\n'
                      'Mulai tahun 2024 kota/kabupaten pengamatan inflasi di Jawa Tengah bertambah 3 (tiga) menjadi 9 kota/kabupaten\n'
                      'Ketiga kabupaten tersebut adalah Wonosobo, Wonogiri, Rembang',
                      style: TextStyle(
                        fontSize: 11,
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
              child: const BodyGrafikInflasiKota(),
              direction: AxisDirection.left,
            ),
          );
        },
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        mini: true,
        child: const Icon(Icons.bar_chart),
      ),
    );
  }
}

extension MyExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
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
