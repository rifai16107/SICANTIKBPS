// ignore_for_file: camel_case_types

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/restAPI/repository_tenaga_kerja.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class TenagaKerjaRowData {
  final String jenisKegiatan;
  final double lk, pr, jml;
  final bool isBold, isTotalUsiaKerja, isIndented;

  const TenagaKerjaRowData({
    required this.jenisKegiatan,
    required this.lk,
    required this.pr,
    required this.jml,
    this.isBold = false,
    this.isTotalUsiaKerja = false,
    this.isIndented = false,
  });
}

class IsiPukA extends StatefulWidget {
  const IsiPukA({super.key});

  @override
  State<IsiPukA> createState() => _IsiPukAState();
}

class _IsiPukAState extends State<IsiPukA> {
  late final Future<dynamic> _futureData = RepositoryTenagaKerja().getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 195.0;
  static const double _numColWidth = 82.0;
  static const double _horizontalBleed = 24.0;
  static const double _regularRowHeight = 22.0;
  static const double _headerLikeRowHeight = 28.0;
  static const double _colGapFillBleed = 20.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => (v ?? 0.0).toStringAsFixed(2);

  Uint8List _normalizeExportBytes(
    dynamic format,
    Uint8List bytes,
    String exportedFileName,
  ) {
    final name = exportedFileName.toLowerCase();
    final fmt = format.toString().toLowerCase();
    final isCsv = name.endsWith('.csv') || fmt.contains('csv');
    if (!isCsv) return bytes;

    final rawText = utf8.decode(bytes, allowMalformed: true);
    final cleaned = rawText.replaceAllMapped(
      RegExp(r'(?<![A-Za-z0-9_])-?\d+\.\d+'),
      (m) {
        final parsed = double.tryParse(m.group(0)!);
        return parsed == null ? m.group(0)! : parsed.round().toString();
      },
    );
    return Uint8List.fromList(utf8.encode(cleaned));
  }

  String _extractYear(List rawList) {
    if (rawList.length <= 4) return '';
    final item = rawList[4];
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

  List<TenagaKerjaRowData> _mapRows(List rawList) {
    if (rawList.length <= 9) return [];
    final pr = rawList[9], lk = rawList[4];

    final akLk = _num(lk.angkatan_kerja), akPr = _num(pr.angkatan_kerja);
    final bkjLk = _num(lk.bekerja), bkjPr = _num(pr.bekerja);
    final pgrLk = _num(lk.pengangguran), pgrPr = _num(pr.pengangguran);
    final bakLk = _num(lk.bkn_angkatan_kerja),
        bakPr = _num(pr.bkn_angkatan_kerja);
    final sklLk = _num(lk.sekolah), sklPr = _num(pr.sekolah);
    final rutaLk = _num(lk.urus_ruta), rutaPr = _num(pr.urus_ruta);
    final lainLk = _num(lk.lainnya), lainPr = _num(pr.lainnya);

    return [
      TenagaKerjaRowData(
        jenisKegiatan: 'Angkatan Kerja',
        lk: akLk,
        pr: akPr,
        jml: akLk + akPr,
        isBold: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: '- Bekerja',
        lk: bkjLk,
        pr: bkjPr,
        jml: bkjLk + bkjPr,
        isIndented: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: '- Pengangguran Terbuka',
        lk: pgrLk,
        pr: pgrPr,
        jml: pgrLk + pgrPr,
        isIndented: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: 'Bukan Angkatan Kerja',
        lk: bakLk,
        pr: bakPr,
        jml: bakLk + bakPr,
        isBold: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: '- Sekolah',
        lk: sklLk,
        pr: sklPr,
        jml: sklLk + sklPr,
        isIndented: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: '- Mengurus Rumah Tangga',
        lk: rutaLk,
        pr: rutaPr,
        jml: rutaLk + rutaPr,
        isIndented: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: '- Lainnya',
        lk: lainLk,
        pr: lainPr,
        jml: lainLk + lainPr,
        isIndented: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: 'Total Penduduk Usia Kerja',
        lk: akLk + bakLk,
        pr: akPr + bakPr,
        jml: akLk + akPr + bakLk + bakPr,
        isBold: true,
        isTotalUsiaKerja: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: 'TPAK',
        lk: _num(lk.tpak),
        pr: _num(pr.tpak),
        jml: _num(lk.tpaktotal),
        isBold: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: 'TKK',
        lk: _num(lk.tkk),
        pr: _num(pr.tkk),
        jml: _num(lk.tkktotal),
        isBold: true,
      ),
      TenagaKerjaRowData(
        jenisKegiatan: 'TPT',
        lk: _num(lk.tpt),
        pr: _num(pr.tpt),
        jml: _num(lk.tpttotal),
        isBold: true,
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
        var status = await Permission.storage.status;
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
          backgroundColor: const Color(0xFF0D47A1),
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
    height: _headerLikeRowHeight,
    child: Center(
      child: Text(
        title,
        textAlign: TextAlign.center,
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
  );

  Widget _dataCell(
    TenagaKerjaRowData row,
    String text, {
    required bool isNumeric,
  }) {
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

    if (!isHeaderStyle) {
      return SizedBox(
        height: cellHeight,
        child: Align(
          alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: isNumeric
                ? const EdgeInsets.symmetric(horizontal: 4)
                : EdgeInsets.only(left: row.isIndented ? 8 : 4, right: 4),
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
              padding: isNumeric
                  ? const EdgeInsets.symmetric(horizontal: 4)
                  : EdgeInsets.only(left: row.isIndented ? 8 : 4, right: 4),
              child: textChild,
            ),
          ),
        ],
      ),
    );
  }

  AdaptiveTableColumn<TenagaKerjaRowData> _numCol(
    String id,
    String title,
    double Function(TenagaKerjaRowData) getter,
  ) {
    return AdaptiveTableColumn<TenagaKerjaRowData>(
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

          final rawList = snapshot.data is List ? snapshot.data as List : [];
          final rows = _mapRows(rawList);
          final year = _extractYear(rawList);
          final fileName = year.isNotEmpty
              ? 'tenaga_kerja_kabkot_$year'
              : 'tenaga_kerja_kabkot';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Text(
                          rawList.isEmpty
                              ? 'Data kosong atau format response bukan List.'
                              : 'Jumlah data (${rawList.length}) kurang dari 10.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : LayoutBuilder(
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
                                child: AdaptiveTableLayout<TenagaKerjaRowData>(
                                  items: rows,
                                  isLoading:
                                      snapshot.connectionState ==
                                      ConnectionState.waiting,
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
                                    onExport:
                                        (
                                          format,
                                          bytes,
                                          exportedFileName,
                                        ) async {
                                          final exportBytes =
                                              _normalizeExportBytes(
                                                format,
                                                bytes,
                                                exportedFileName,
                                              );
                                          await _showExportDestinationSheet(
                                            scaffoldContext,
                                            exportBytes,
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
                                        alternateRowBackgroundColor:
                                            const Color(0xFFE3F2FD),
                                        useAlternateRows: true,
                                      ),
                                  columns: [
                                    AdaptiveTableColumn<TenagaKerjaRowData>(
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
                                    _numCol('lk', 'Lk', (r) => r.lk),
                                    _numCol('pr', 'Pr', (r) => r.pr),
                                    _numCol('jml', 'Jml', (r) => r.jml),
                                  ],
                                  valueProviders: {
                                    'jenis_kegiatan': (d) => d.jenisKegiatan,
                                    'lk': (d) => d.lk.round().toDouble(),
                                    'pr': (d) => d.pr.round().toDouble(),
                                    'jml': (d) => d.jml.round().toDouble(),
                                  },
                                ),
                              ),
                            ),
                          );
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
              const SizedBox(height: 15),
            ],
          );
        },
      ),
    );
  }
}
