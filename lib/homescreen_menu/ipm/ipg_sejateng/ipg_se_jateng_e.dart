// ignore_for_file: camel_case_types, library_private_types_in_public_api

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipg_sejateng/body_grafik_ipg_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipg_sejateng/body_grafik_ipglk_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipg_sejateng/body_grafik_ipgpr_kabkot.dart';
import 'package:bps_cilacap/restAPI/repository_ipg_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _IpgKabkotERowData {
  final String kabKota;
  final double ipmLk;
  final double ipmPr;
  final double ipg;
  final bool isTotal;

  const _IpgKabkotERowData({
    required this.kabKota,
    required this.ipmLk,
    required this.ipmPr,
    required this.ipg,
    this.isTotal = false,
  });
}

class IpgKabkotE extends StatefulWidget {
  const IpgKabkotE({Key? key}) : super(key: key);

  @override
  State<IpgKabkotE> createState() => _IpgKabkotEState();
}

class _IpgKabkotEState extends State<IpgKabkotE> {
  final RepositoryIpgKabkot repositoryIpgKabkot = RepositoryIpgKabkot();
  late final Future<dynamic> _futureData = repositoryIpgKabkot.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _blueAccent = Color(0xFF1976D2);
  static const double _firstColWidth = 155.0;
  static const double _numColWidth = 100.0;
  static const double _headerRowHeight = 38.0;
  static const double _totalRowHeight = 28.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 420.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  dynamic _readField(dynamic item, String key) {
    if (item == null) return null;
    if (item is Map) return item[key];
    try {
      switch (key) {
        case 'tahun':
          return (item as dynamic).tahun;
        case 'kab_kota':
          return (item as dynamic).kab_kota;
        case 'ipm_lk_n5':
          return (item as dynamic).ipm_lk_n5;
        case 'ipm_pr_n5':
          return (item as dynamic).ipm_pr_n5;
        case 'ipg_n5':
          return (item as dynamic).ipg_n5;
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  /// Mengambil tahun periode _n5 dari field `tahun` menggunakan substring(20, 24)
  /// dengan fallback regex jika panjang string lebih pendek.
  String _extractYearN5(List rawList) {
    if (rawList.isEmpty) return '';
    final raw = (_readField(rawList[0], 'tahun') ?? '').toString().trim();

    if (raw.length >= 24) {
      final candidate = raw.substring(20, 24);
      if (RegExp(r'^(19|20)\d{2}$').hasMatch(candidate)) {
        return candidate;
      }
    }

    final matches = RegExp(r'(19|20)\d{2}').allMatches(raw).toList();
    if (matches.isNotEmpty) {
      return matches.last.group(0)!;
    }
    return raw;
  }

  List<_IpgKabkotERowData> _mapRows(List isiipgkabkot) {
    if (isiipgkabkot.isEmpty) return const [];
    final count = isiipgkabkot.length >= 36 ? 36 : isiipgkabkot.length;

    return List.generate(count, (i) {
      final item = isiipgkabkot[i];
      final ipmLk = _num(_readField(item, 'ipm_lk_n5'));
      final ipmPr = _num(_readField(item, 'ipm_pr_n5'));
      final rawIpg = _readField(item, 'ipg_n5');
      final ipg = rawIpg != null
          ? _num(rawIpg)
          : (ipmLk == 0.0 ? 0.0 : (ipmPr / ipmLk) * 100.0);

      return _IpgKabkotERowData(
        kabKota: (_readField(item, 'kab_kota') ?? '').toString(),
        ipmLk: ipmLk,
        ipmPr: ipmPr,
        ipg: ipg,
        isTotal: i == count - 1,
      );
    });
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
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12.0,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _dataCell(
    _IpgKabkotERowData row,
    String text, {
    required bool isNumeric,
  }) {
    final bool isTotalRow = row.isTotal;

    final Widget textChild = Text(
      text,
      maxLines: isNumeric ? 1 : null,
      softWrap: !isNumeric,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontWeight: isTotalRow ? FontWeight.bold : FontWeight.normal,
        fontSize: isTotalRow ? 13.0 : 12.5,
        height: 1.05,
        color: isTotalRow ? Colors.white : Colors.black,
      ),
    );

    if (!isTotalRow) {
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

  AdaptiveTableColumn<_IpgKabkotERowData> _numCol(
    String id,
    String headerTitle,
    String exportTitle,
    double Function(_IpgKabkotERowData) getter, {
    int decimals = 2,
  }) {
    return AdaptiveTableColumn<_IpgKabkotERowData>(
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

          final String year = _extractYearN5(rawList);
          final String fileName = year.isNotEmpty
              ? 'ipg_kabkot_$year'
              : 'ipg_kabkot';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 96),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_IpgKabkotERowData>(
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
                    AdaptiveTableColumn<_IpgKabkotERowData>(
                      id: 'kab_kota',
                      title: 'Kabupaten/Kota',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Kabupaten/\nKota'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.kabKota, isNumeric: false),
                    ),
                    _numCol('ipm_lk', 'IPM Lk', 'IPM Lk', (r) => r.ipmLk),
                    _numCol('ipm_pr', 'IPM Pr', 'IPM Pr', (r) => r.ipmPr),
                    _numCol('ipg', 'IPG', 'IPG', (r) => r.ipg),
                  ],
                  valueProviders: {
                    'kab_kota': (d) => d.kabKota,
                    'ipm_lk': (d) => d.ipmLk,
                    'ipm_pr': (d) => d.ipmPr,
                    'ipg': (d) => d.ipg,
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 6, right: 6),
                child: Text(
                  'Keterangan :',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 3, left: 14, right: 6),
                child: Text(
                  'Komponen penyusun IPM menurut jenis kelamin sama dengan komponen pembentuk IPM, terdiri dari UHH, RLS, HLS, PPP.',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.normal),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 3, left: 14, right: 6),
                child: Text(
                  'IPG yang ada pada tabel merupakan perbandingan/persentase [IPG/IPM] Perempuan terhadap [IPG/IPM] Laki-laki.',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.normal),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 6, right: 6, bottom: 10),
                child: Text(
                  'Sumber Data : Survei Sosial Ekonomi Nasional (SUSENAS)',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
      floatingActionButton: SpeedDial(
        icon: Icons.bar_chart_outlined,
        visible: true,
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        activeIcon: Icons.close,
        buttonSize: const Size(45, 45),
        curve: Curves.elasticInOut,
        direction: SpeedDialDirection.up,
        closeManually: false,
        children: [
          SpeedDialChild(
            backgroundColor: _blueAccent,
            foregroundColor: Colors.white,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikIpglkKabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: '[IPG] IPM Laki-Laki',
            labelBackgroundColor: _bluePrimary,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: _blueAccent,
            foregroundColor: Colors.white,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikIpgprKabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: '[IPG] IPM Perempuan',
            labelBackgroundColor: _bluePrimary,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: _blueAccent,
            foregroundColor: Colors.white,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikIpgKabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'IPG',
            labelBackgroundColor: _bluePrimary,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
        ],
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
