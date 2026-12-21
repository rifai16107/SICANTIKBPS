// ignore_for_file: library_private_types_in_public_api, prefer_interpolation_to_compose_strings, camel_case_types

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/idg_cilacap/body_grafik_idg.dart';
import 'package:bps_cilacap/restAPI/repository_idg.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _IdgRowData {
  final String komponen;
  final double v1;
  final double v2;
  final double v3;
  final double v4;
  final double v5;
  final bool isTotal;

  const _IdgRowData({
    required this.komponen,
    required this.v1,
    required this.v2,
    required this.v3,
    required this.v4,
    required this.v5,
    this.isTotal = false,
  });
}

class IdgKabContent extends StatefulWidget {
  const IdgKabContent({Key? key}) : super(key: key);

  @override
  _IdgKabContentState createState() => _IdgKabContentState();
}

class _IdgKabContentState extends State<IdgKabContent> {
  final RepositoryIdg repositoryidg = RepositoryIdg();
  late final Future<dynamic> _futureData = repositoryidg.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 210.0;
  static const double _numColWidth = 90.0;
  static const double _headerRowHeight = 38.0;
  static const double _totalRowHeight = 34.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 380.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => (v ?? 0.0).toStringAsFixed(2);

  List<_IdgRowData> _mapRows(List isiidg) {
    if (isiidg.length < 5) return const [];

    return [
      _IdgRowData(
        komponen: 'Sumbangan Pendapatan Perempuan (persen)',
        v1: _num(isiidg[0].pendapatan),
        v2: _num(isiidg[1].pendapatan),
        v3: _num(isiidg[2].pendapatan),
        v4: _num(isiidg[3].pendapatan),
        v5: _num(isiidg[4].pendapatan),
      ),
      _IdgRowData(
        komponen: 'Perempuan Sebagai Tenaga Profesional (persen)',
        v1: _num(isiidg[0].profesional),
        v2: _num(isiidg[1].profesional),
        v3: _num(isiidg[2].profesional),
        v4: _num(isiidg[3].profesional),
        v5: _num(isiidg[4].profesional),
      ),
      _IdgRowData(
        komponen: 'Keterlibatan Perempuan di Parlemen (persen)',
        v1: _num(isiidg[0].parlemen),
        v2: _num(isiidg[1].parlemen),
        v3: _num(isiidg[2].parlemen),
        v4: _num(isiidg[3].parlemen),
        v5: _num(isiidg[4].parlemen),
      ),
      _IdgRowData(
        komponen: 'IDG',
        v1: _num(isiidg[0].idg),
        v2: _num(isiidg[1].idg),
        v3: _num(isiidg[2].idg),
        v4: _num(isiidg[3].idg),
        v5: _num(isiidg[4].idg),
        isTotal: true,
      ),
    ];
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
          fontSize: 12.5,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _dataCell(_IdgRowData row, String text, {required bool isNumeric}) {
    final bool isTotalRow = row.isTotal;

    final Widget textChild = Text(
      text,
      maxLines: isNumeric ? 1 : null,
      softWrap: !isNumeric,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontWeight: isTotalRow ? FontWeight.bold : FontWeight.normal,
        fontSize: isTotalRow ? 13.0 : 12.0,
        color: isTotalRow ? Colors.white : Colors.black,
      ),
    );

    if (!isTotalRow) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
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

  AdaptiveTableColumn<_IdgRowData> _numCol(
    String id,
    String title,
    double Function(_IdgRowData) getter,
  ) {
    return AdaptiveTableColumn<_IdgRowData>(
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
      appBar: AppBar(
        backgroundColor: Colors.black87,
        title: const Text(
          '[IDG] Indeks Pemberdayaan Gender',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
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
            return Center(
              child: Text(
                rawList.isEmpty
                    ? 'Data kosong atau format response bukan List.'
                    : 'Jumlah data (${rawList.length}) kurang dari 5.',
                textAlign: TextAlign.center,
              ),
            );
          }

          final String tahun1 = (rawList[0].tahun ?? '').toString();
          final String tahun2 = (rawList[1].tahun ?? '').toString();
          final String tahun3 = (rawList[2].tahun ?? '').toString();
          final String tahun4 = (rawList[3].tahun ?? '').toString();
          final String tahun5 = (rawList[4].tahun ?? '').toString();

          final String fileName = tahun1.isNotEmpty && tahun5.isNotEmpty
              ? 'idg_kab_cilacap_${tahun1}_$tahun5'
              : 'idg_kab_cilacap';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 88),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                child: Text(
                  'Indeks Pemberdayaan Gender (IDG) Kabupaten Cilacap, $tahun1-$tahun5',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_IdgRowData>(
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
                    AdaptiveTableColumn<_IdgRowData>(
                      id: 'komponen',
                      title: 'IDG & Komponennya',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('IDG &\nKomponennya'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.komponen, isNumeric: false),
                    ),
                    _numCol('th1', tahun1, (r) => r.v1),
                    _numCol('th2', tahun2, (r) => r.v2),
                    _numCol('th3', tahun3, (r) => r.v3),
                    _numCol('th4', tahun4, (r) => r.v4),
                    _numCol('th5', tahun5, (r) => r.v5),
                  ],
                  valueProviders: {
                    'komponen': (d) => d.komponen,
                    'th1': (d) => d.v1,
                    'th2': (d) => d.v2,
                    'th3': (d) => d.v3,
                    'th4': (d) => d.v4,
                    'th5': (d) => d.v5,
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 1, left: 4, right: 4),
                child: Text(
                  'Sumber Data :\n '
                  'Survei Sosial Ekonomi Nasional (Susenas)\n'
                  ' Survei Angkatan Kerja Nasional (Sakernas)\n'
                  ' Data lain dari kelembagaan legislatif',
                  style: TextStyle(fontSize: 11, color: Colors.black),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            CustomPageRoute(
              child: const BodyGrafikIdg(),
              direction: AxisDirection.left,
            ),
          );
        },
        child: const Icon(Icons.bar_chart_sharp),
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
