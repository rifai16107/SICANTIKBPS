// ignore_for_file: camel_case_types, library_private_types_in_public_api

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipm_kabkot/body_grafik_hls_se_jateng.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipm_kabkot/body_grafik_ipm_se_jateng.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipm_kabkot/body_grafik_ppp_se_jateng.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipm_kabkot/body_grafik_rls_se_jateng.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipm_kabkot/body_grafik_uhh_se_jateng.dart';
import 'package:bps_cilacap/restAPI/repository_ipm_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _IpmKabkotRowData {
  final String kabKota;
  final double uhh;
  final double rls;
  final double hls;
  final double ppp;
  final double ipm;
  final bool isTotal;

  const _IpmKabkotRowData({
    required this.kabKota,
    required this.uhh,
    required this.rls,
    required this.hls,
    required this.ppp,
    required this.ipm,
    this.isTotal = false,
  });
}

class IpmKabkotE extends StatefulWidget {
  const IpmKabkotE({Key? key}) : super(key: key);

  @override
  State<IpmKabkotE> createState() => _IpmKabkotEState();
}

class _IpmKabkotEState extends State<IpmKabkotE> {
  final RepositoryIpmKabkot repositoryIpmKabkot = RepositoryIpmKabkot();
  late final Future<dynamic> _futureData = repositoryIpmKabkot.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 150.0;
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

  String _extractYear(List rawList) {
    if (rawList.isEmpty) return '';
    final item = rawList[0];
    String raw = '';
    try {
      raw =
          (item is Map ? item['tahun_new'] : (item as dynamic).tahun_new)
              ?.toString()
              .trim() ??
          '';
    } catch (_) {
      return '';
    }
    if (raw.length >= 4) {
      return raw.substring(0, 4);
    }
    final match = RegExp(r'(19|20)\d{2}').firstMatch(raw);
    if (match != null) return match.group(0)!;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 9 ? digits.substring(5, 9) : raw;
  }

  List<_IpmKabkotRowData> _mapRows(List isiipmkabkot) {
    if (isiipmkabkot.isEmpty) return const [];
    final count = isiipmkabkot.length >= 36 ? 36 : isiipmkabkot.length;

    return List.generate(count, (i) {
      final item = isiipmkabkot[i];
      return _IpmKabkotRowData(
        kabKota: (item.kab_kota ?? '').toString(),
        uhh: _num(item.uhh),
        rls: _num(item.rls),
        hls: _num(item.hls),
        ppp: _num(item.ppp),
        ipm: _num(item.ipm_lfsp2020),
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
    _IpmKabkotRowData row,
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

  AdaptiveTableColumn<_IpmKabkotRowData> _numCol(
    String id,
    String headerTitle,
    String exportTitle,
    double Function(_IpmKabkotRowData) getter, {
    int decimals = 2,
  }) {
    return AdaptiveTableColumn<_IpmKabkotRowData>(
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

          final String year = _extractYear(rawList);
          final String fileName = year.isNotEmpty
              ? 'ipm_kabkot_$year'
              : 'ipm_kabkot';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 96),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_IpmKabkotRowData>(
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
                    AdaptiveTableColumn<_IpmKabkotRowData>(
                      id: 'kab_kota',
                      title: 'Kabupaten/Kota',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Kabupaten/\nKota'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.kabKota, isNumeric: false),
                    ),
                    _numCol('uhh', 'UHH\n(tahun)', 'UHH (tahun)', (r) => r.uhh),
                    _numCol('rls', 'RLS\n(tahun)', 'RLS (tahun)', (r) => r.rls),
                    _numCol('hls', 'HLS\n(tahun)', 'HLS (tahun)', (r) => r.hls),
                    _numCol(
                      'ppp',
                      'PPP\n(juta Rp)',
                      'PPP (juta Rp)',
                      (r) => r.ppp,
                      decimals: 3,
                    ),
                    _numCol('ipm', 'IPM', 'IPM', (r) => r.ipm),
                  ],
                  valueProviders: {
                    'kab_kota': (d) => d.kabKota,
                    'uhh': (d) => d.uhh,
                    'rls': (d) => d.rls,
                    'hls': (d) => d.hls,
                    'ppp': (d) => d.ppp,
                    'ipm': (d) => d.ipm,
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
                  'Tahun 2019 UHH dihitung berdasarkan SP2010, tahun 2020-2023 UHH dihitung berdasarkan SP2020 Long Form.\n'
                  'UHH : Usia Harapan Hidup (tahun).\n'
                  'RLS : Rata-rata Lama Sekolah (tahun).\n'
                  'HLS : Harapan Lama Sekolah (tahun).\n'
                  'PPP : Pengeluaran Per kapita disesuaikan/Purchasing Power Parity (Juta Rupiah).\n'
                  'IPM : Indeks Pembangunan Manusia (Human Development Index).',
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
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: SpeedDial(
          icon: Icons.bar_chart,
          visible: true,
          backgroundColor: _bluePrimary,
          foregroundColor: Colors.white,
          activeIcon: Icons.close,
          buttonSize: const Size(48, 48),
          curve: Curves.elasticInOut,
          direction: SpeedDialDirection.up,
          closeManually: false,
          children: [
            SpeedDialChild(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              child: const Icon(Icons.bar_chart),
              onTap: () {
                Navigator.push(
                  context,
                  CustomPageRoute(
                    child: const BodyGrafikIpmSejateng(),
                    direction: AxisDirection.left,
                  ),
                );
              },
              label: 'IPM',
              labelBackgroundColor: Colors.black,
              labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            SpeedDialChild(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              child: const Icon(Icons.bar_chart),
              onTap: () {
                Navigator.push(
                  context,
                  CustomPageRoute(
                    child: const BodyGrafikUhhSejateng(),
                    direction: AxisDirection.left,
                  ),
                );
              },
              label: 'UHH',
              labelBackgroundColor: Colors.black,
              labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            SpeedDialChild(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              child: const Icon(Icons.bar_chart),
              onTap: () {
                Navigator.push(
                  context,
                  CustomPageRoute(
                    child: const BodyGrafikRlsSejateng(),
                    direction: AxisDirection.left,
                  ),
                );
              },
              label: 'RLS',
              labelBackgroundColor: Colors.black,
              labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            SpeedDialChild(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              child: const Icon(Icons.bar_chart),
              onTap: () {
                Navigator.push(
                  context,
                  CustomPageRoute(
                    child: const BodyGrafikHlsSejateng(),
                    direction: AxisDirection.left,
                  ),
                );
              },
              label: 'HLS',
              labelBackgroundColor: Colors.black,
              labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            SpeedDialChild(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              child: const Icon(Icons.bar_chart),
              onTap: () {
                Navigator.push(
                  context,
                  CustomPageRoute(
                    child: const BodyGrafikPppSejateng(),
                    direction: AxisDirection.left,
                  ),
                );
              },
              label: 'PPP',
              labelBackgroundColor: Colors.black,
              labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ],
        ),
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
