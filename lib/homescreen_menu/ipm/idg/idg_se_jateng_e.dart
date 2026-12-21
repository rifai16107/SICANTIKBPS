// ignore_for_file: camel_case_types, library_private_types_in_public_api

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/idg/body_grafik_idg_kabkot.dart';
import 'package:bps_cilacap/restAPI/repository_idg_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _IdgKabkotRowData {
  final String kabKota;
  final double pendapatann5;
  final double profesionaln5;
  final double parlemenn5;
  final double idgn5;
  final bool isTotal;

  const _IdgKabkotRowData({
    required this.kabKota,
    required this.pendapatann5,
    required this.profesionaln5,
    required this.parlemenn5,
    required this.idgn5,
    this.isTotal = false,
  });
}

class IdgKabkotE extends StatefulWidget {
  const IdgKabkotE({Key? key}) : super(key: key);

  @override
  State<IdgKabkotE> createState() => _IdgKabkotEState();
}

class _IdgKabkotEState extends State<IdgKabkotE> {
  final RepositoryIdgKabkot repositoryIdgKabkot = RepositoryIdgKabkot();
  late final Future<dynamic> _futureData = repositoryIdgKabkot.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 155.0;
  static const double _numColWidth = 145.0;
  static const double _headerRowHeight = 46.0;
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
        case 'pendapatan_n5':
          return (item as dynamic).pendapatan_n5;
        case 'profesional_n5':
          return (item as dynamic).profesional_n5;
        case 'parlemen_n5':
          return (item as dynamic).parlemen_n5;
        case 'idg_n5':
          return (item as dynamic).idg_n5;
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  String _extractYear(List rawList) {
    if (rawList.isEmpty) return '';
    final raw = (_readField(rawList[0], 'tahun') ?? '').toString().trim();
    final matches = RegExp(r'(19|20)\d{2}').allMatches(raw).toList();
    if (matches.isNotEmpty) {
      return matches.last.group(0)!;
    }
    if (raw.length >= 4) {
      return raw.substring(raw.length - 4);
    }
    return raw;
  }

  List<_IdgKabkotRowData> _mapRows(List isiidgkabkot) {
    if (isiidgkabkot.isEmpty) return const [];
    final count = isiidgkabkot.length >= 36 ? 36 : isiidgkabkot.length;

    return List.generate(count, (i) {
      final item = isiidgkabkot[i];
      return _IdgKabkotRowData(
        kabKota: (_readField(item, 'kab_kota') ?? '').toString(),
        pendapatann5: _num(_readField(item, 'pendapatan_n5')),
        profesionaln5: _num(_readField(item, 'profesional_n5')),
        parlemenn5: _num(_readField(item, 'parlemen_n5')),
        idgn5: _num(_readField(item, 'idg_n5')),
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

  Widget _dataCell(
    _IdgKabkotRowData row,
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

  AdaptiveTableColumn<_IdgKabkotRowData> _numCol(
    String id,
    String headerTitle,
    String exportTitle,
    double Function(_IdgKabkotRowData) getter, {
    int decimals = 2,
  }) {
    return AdaptiveTableColumn<_IdgKabkotRowData>(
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
          final String fileName =
              year.isNotEmpty ? 'idg_kabkot_$year' : 'idg_kabkot';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 84),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_IdgKabkotRowData>(
                  items: rows,
                  isLoading: snapshot.connectionState == ConnectionState.waiting,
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
                  theme: AdaptiveTableTheme.light(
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
                    AdaptiveTableColumn<_IdgKabkotRowData>(
                      id: 'kab_kota',
                      title: 'Kabupaten/Kota',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Kabupaten/\nKota'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.kabKota, isNumeric: false),
                    ),
                    _numCol(
                      'pendapatan_n5',
                      'Sumbangan\nPendapatan\nPerempuan (%)',
                      'Sumbangan Pendapatan Perempuan (%)',
                      (r) => r.pendapatann5,
                    ),
                    _numCol(
                      'profesional_n5',
                      'Perempuan Sbg\nTenaga\nProfesional (%)',
                      'Perempuan Sbg Tenaga Profesional (%)',
                      (r) => r.profesionaln5,
                    ),
                    _numCol(
                      'parlemen_n5',
                      'Keterlibatan\nPerempuan\ndi Parlemen (%)',
                      'Keterlibatan Perempuan di Parlemen (%)',
                      (r) => r.parlemenn5,
                    ),
                    _numCol(
                      'idg_n5',
                      'Indeks\nPemberdayaan\nGender (IDG)',
                      'Indeks Pemberdayaan Gender (IDG)',
                      (r) => r.idgn5,
                    ),
                  ],
                  valueProviders: {
                    'kab_kota': (d) => d.kabKota,
                    'pendapatan_n5': (d) => d.pendapatann5,
                    'profesional_n5': (d) => d.profesionaln5,
                    'parlemen_n5': (d) => d.parlemenn5,
                    'idg_n5': (d) => d.idgn5,
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 6, right: 6, bottom: 10),
                child: Text(
                  'Sumber Data : BPS, diolah dari berbagai sumber.',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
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
              child: const BodyGrafikIdgKabkot(),
              direction: AxisDirection.left,
            ),
          );
        },
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        mini: true,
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
  ) =>
      SlideTransition(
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