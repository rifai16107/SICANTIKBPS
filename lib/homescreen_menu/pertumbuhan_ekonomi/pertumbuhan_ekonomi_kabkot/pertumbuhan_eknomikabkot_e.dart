// ignore_for_file: camel_case_types, prefer_doubleerpolation_to_compose_strings, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/pertumbuhan_ekonomi/pertumbuhan_ekonomi_kabkot/body_grafik_pdrbadhk_kabkota.dart';
import 'package:bps_cilacap/homescreen_menu/pertumbuhan_ekonomi/pertumbuhan_ekonomi_kabkot/body_grafik_pertumb_ekonomi_kabkota.dart';
import 'package:bps_cilacap/restAPI/repository_pdrb_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _PertumbuhanEkonomiKabkotERow {
  final String wilayah;
  final double pdrbAdhk;
  final double pe;
  final String tahun;
  final bool isSummary;

  const _PertumbuhanEkonomiKabkotERow({
    required this.wilayah,
    required this.pdrbAdhk,
    required this.pe,
    required this.tahun,
    this.isSummary = false,
  });
}

class PertumbuhanEknomiKabkotE extends StatefulWidget {
  const PertumbuhanEknomiKabkotE({Key? key}) : super(key: key);

  @override
  State<PertumbuhanEknomiKabkotE> createState() =>
      _PertumbuhanEknomiKabkotEState();
}

final RepositoryPdrbKabkot repositorypdrb = RepositoryPdrbKabkot();

class _PertumbuhanEknomiKabkotEState extends State<PertumbuhanEknomiKabkotE> {
  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _blueAccent = Color(0xFF1976D2);

  // Table & row height settings (matching IpmKabkotA style + centered PE column)
  static const double _firstColWidth = 175.0;
  static const double _numColWidth = 112.0;
  static const double _peColWidth = 144.0;
  static const double _headerRowHeight = 40.0;
  static const double _dataRowHeight = 28.0;
  static const double _totalRowHeight = 30.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 420.0;

  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = repositorypdrb.getData().then(
      (value) => value is List ? List<dynamic>.from(value) : <dynamic>[],
    );
  }

  double _parseValue(dynamic raw) {
    final cleaned = (raw ?? '0').toString().replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  String _readField(dynamic item, String key) {
    if (item == null) return '';
    if (item is Map) {
      return (item[key] ?? '').toString().trim();
    }
    try {
      switch (key) {
        case 'wilayah':
          return (item.wilayah ?? '').toString().trim();
        case 'pdrb_adhk5':
          return (item.pdrb_adhk5 ?? '0').toString().trim();
        case 'pe5':
          return (item.pe5 ?? '0').toString().trim();
        case 'tahun':
          return (item.tahun ?? '').toString().trim();
        case 'created_at':
          return (item.created_at ?? '').toString().trim();
      }
    } catch (_) {}
    return '';
  }

  String _extractYear(List<dynamic> rawList) {
    for (final item in rawList) {
      final rawTahun = _readField(item, 'tahun');
      if (rawTahun.length >= 24) {
        return rawTahun.substring(20, 24);
      }
      if (rawTahun.length >= 4) {
        return rawTahun.substring(0, 4);
      }

      final years = RegExp(
        r'\b(?:19|20)\d{2}\b',
      ).allMatches(rawTahun).map((m) => m.group(0)!).toList();
      if (years.isNotEmpty) return years.last;

      final rawCreated = _readField(item, 'created_at');
      final createdMatch = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(rawCreated);
      if (createdMatch != null) return createdMatch.group(0)!;
    }
    return '';
  }

  String _extractFootnoteYears(List<dynamic> rawList) {
    if (rawList.isEmpty) return '';
    return _readField(rawList.first, 'tahun');
  }

  String _formatWilayahLabel(int index, String wilayah) {
    final trimmed = wilayah.trim();
    if (index < 29) {
      final code = (index + 1).toString().padLeft(2, '0');
      return '$code. $trimmed';
    }
    if (index < 35) {
      final code = (71 + (index - 29)).toString();
      return '$code. $trimmed';
    }
    return ' $trimmed';
  }

  List<_PertumbuhanEkonomiKabkotERow> _mapRows(
    List<dynamic> rawList,
    String fallbackYear,
  ) {
    final List<_PertumbuhanEkonomiKabkotERow> rows = [];
    final int kabkotCount = rawList.length >= 35 ? 35 : rawList.length;

    for (int i = 0; i < kabkotCount; i++) {
      final item = rawList[i];
      final itemYear = _readField(item, 'tahun');
      rows.add(
        _PertumbuhanEkonomiKabkotERow(
          wilayah: _formatWilayahLabel(i, _readField(item, 'wilayah')),
          pdrbAdhk: _parseValue(_readField(item, 'pdrb_adhk5')),
          pe: _parseValue(_readField(item, 'pe5')),
          tahun: itemYear.isNotEmpty ? itemYear : fallbackYear,
        ),
      );
    }

    if (rawList.length >= 36) {
      final prov = rawList[35];
      final provYear = _readField(prov, 'tahun');
      rows.add(
        _PertumbuhanEkonomiKabkotERow(
          wilayah: _formatWilayahLabel(35, _readField(prov, 'wilayah')),
          pdrbAdhk: _parseValue(_readField(prov, 'pdrb_adhk5')),
          pe: _parseValue(_readField(prov, 'pe5')),
          tahun: provYear.isNotEmpty ? provYear : fallbackYear,
          isSummary: true,
        ),
      );
    }

    return rows;
  }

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
    final isPdf = name.endsWith('.pdf') || fmtStr.contains('pdf');
    if (isWord || isPdf) return bytes;

    final isCsv = name.endsWith('.csv') || fmtStr.contains('csv');
    if (isCsv) {
      final rawText = utf8.decode(bytes, allowMalformed: true);
      final numPattern = RegExp(r'(?<![A-Za-z0-9_])-?\d+(?:\.\d+)?');
      final lines = rawText.split('\n');
      final cleanedLines = lines.map((line) {
        if (line.trim().isEmpty) return line;
        final sep = line.contains(';') && !line.contains(',') ? ';' : ',';
        final cols = line.split(sep);
        for (int i = 1; i < cols.length; i++) {
          cols[i] = cols[i].replaceAllMapped(numPattern, (m) {
            final parsed = double.tryParse(m.group(0)!);
            return parsed == null ? m.group(0)! : parsed.toStringAsFixed(2);
          });
        }
        return cols.join(sep);
      });
      return Uint8List.fromList(utf8.encode(cleanedLines.join('\n')));
    }

    final isXlsx = name.endsWith('.xlsx') || fmtStr.contains('xlsx');
    if (isXlsx) {
      try {
        return _forceTwoDecimalsInXlsx(bytes);
      } catch (_) {
        return bytes;
      }
    }

    return bytes;
  }

  Uint8List _forceTwoDecimalsInXlsx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    final output = Archive();

    final decimalFormatCodeRegex = RegExp(r'0\.0+');
    final numFmtIdAttrRegex = RegExp(r'numFmtId="(0|2|4)"');
    final cellTagRegex = RegExp(r'<c\b([^>]*)>([\s\S]*?)</c>');
    final vTagRegex = RegExp(r'(<v[^>]*>)([^<]+)(</v>)');
    final numberRegex = RegExp(r'^-?\d+(?:\.\d+)?$');
    final firstColRegex = RegExp(r'\br="A\d+"');

    for (final file in archive) {
      if (!file.isFile) {
        output.addFile(file);
        continue;
      }

      final data = file.content as List<int>;
      final path = file.name;

      if (path == 'xl/styles.xml') {
        var xml = utf8.decode(data, allowMalformed: true);
        xml = xml.replaceAllMapped(RegExp(r'formatCode="([^"]*)"'), (m) {
          final cleaned = m
              .group(1)!
              .replaceAll(decimalFormatCodeRegex, '0.00');
          return 'formatCode="$cleaned"';
        });
        xml = xml.replaceAllMapped(numFmtIdAttrRegex, (_) => 'numFmtId="2"');
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }

      if (path.startsWith('xl/worksheets/sheet') && path.endsWith('.xml')) {
        var xml = utf8.decode(data, allowMalformed: true);
        xml = xml.replaceAllMapped(cellTagRegex, (match) {
          final attrs = match.group(1)!;
          final inner = match.group(2)!;
          if (firstColRegex.hasMatch(attrs) ||
              attrs.contains('t="s"') ||
              attrs.contains('t="str"') ||
              attrs.contains('t="inlineStr"')) {
            return match.group(0)!;
          }

          final updatedInner = inner.replaceAllMapped(vTagRegex, (vMatch) {
            final raw = vMatch.group(2)!.trim();
            if (!numberRegex.hasMatch(raw)) return vMatch.group(0)!;
            final parsed = double.tryParse(raw);
            if (parsed == null) return vMatch.group(0)!;
            return '${vMatch.group(1)}${parsed.toStringAsFixed(2)}${vMatch.group(3)}';
          });

          return '<c$attrs>$updatedInner</c>';
        });
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }

      output.addFile(ArchiveFile(path, data.length, data));
    }

    final zipped = ZipEncoder().encode(output);
    return zipped == null ? bytes : Uint8List.fromList(zipped);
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

  Widget _headerCell(
    String title, {
    double horizontalPadding = 4,
    double fontSize = 12.0,
    int maxLines = 2,
    bool softWrap = true,
  }) => SizedBox(
    height: _headerRowHeight,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        child: Text(
          title,
          textAlign: TextAlign.center,
          softWrap: softWrap,
          maxLines: maxLines,
          overflow: TextOverflow.clip,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: fontSize,
            height: 1.1,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );

  Widget _dataCell(
    _PertumbuhanEkonomiKabkotERow row,
    String text, {
    required bool isNumeric,
    Alignment? align,
    TextAlign? textAlign,
  }) {
    final bool isTotalRow = row.isSummary;
    final Alignment effectiveAlign =
        align ?? (isNumeric ? Alignment.centerRight : Alignment.centerLeft);
    final TextAlign effectiveTextAlign =
        textAlign ?? (isNumeric ? TextAlign.right : TextAlign.left);

    final Widget textChild = Text(
      text,
      textAlign: effectiveTextAlign,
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
      return SizedBox(
        height: _dataRowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Align(alignment: effectiveAlign, child: textChild),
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
            alignment: effectiveAlign,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: textChild,
            ),
          ),
        ],
      ),
    );
  }

  AdaptiveTableColumn<_PertumbuhanEkonomiKabkotERow> _numCol(
    String id,
    String headerTitle,
    String exportTitle,
    double Function(_PertumbuhanEkonomiKabkotERow) getter, {
    double width = _numColWidth,
    double headerFontSize = 12.0,
    double headerHorizontalPadding = 4,
    int headerMaxLines = 2,
    bool headerSoftWrap = true,
    Alignment cellAlignment = Alignment.centerRight,
    TextAlign cellTextAlign = TextAlign.right,
    int decimals = 2,
  }) {
    return AdaptiveTableColumn<_PertumbuhanEkonomiKabkotERow>(
      id: id,
      title: exportTitle,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _headerCell(
        headerTitle,
        horizontalPadding: headerHorizontalPadding,
        fontSize: headerFontSize,
        maxLines: headerMaxLines,
        softWrap: headerSoftWrap,
      ),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, decimals),
      cellBuilder: (_, row) => _dataCell(
        row,
        Format.convertTo(getter(row), decimals),
        isNumeric: true,
        align: cellAlignment,
        textAlign: cellTextAlign,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder<List<dynamic>>(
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

          final rawList = snapshot.data ?? const <dynamic>[];
          final year = _extractYear(rawList);
          final rows = _mapRows(rawList, year);
          if (rows.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final rawTahun = _extractFootnoteYears(rawList);
          final thn1 = rawTahun.length >= 19 ? rawTahun.substring(15, 19) : '';
          final thn2 = rawTahun.length >= 24 ? rawTahun.substring(20, 24) : '';
          final String exportFileName = year.isNotEmpty
              ? 'pertumbuhan_ekonomi_kabkot_e_$year'
              : 'pertumbuhan_ekonomi_kabkot_e';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 84),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_PertumbuhanEkonomiKabkotERow>(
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
                      final normalizedBytes = _normalizeExportBytes(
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
                        cardMargin: EdgeInsets.zero,
                        headerBackgroundColor: _bluePrimary,
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                  columns: [
                    AdaptiveTableColumn<_PertumbuhanEkonomiKabkotERow>(
                      id: 'wilayah',
                      title: 'Kabupaten/Kota',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) => _headerCell('Kabupaten/\nKota'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.wilayah, isNumeric: false),
                    ),
                    _numCol(
                      'pdrb_adhk',
                      'PDRB ADHK',
                      'PDRB ADHK',
                      (r) => r.pdrbAdhk,
                    ),
                    _numCol(
                      'pe',
                      'Pertumbuhan\nEkonomi',
                      'Pertumbuhan Ekonomi',
                      (r) => r.pe,
                      width: _peColWidth,
                      headerFontSize: 12.0,
                      headerHorizontalPadding: 0,
                      headerMaxLines: 2,
                      headerSoftWrap: true,
                      cellAlignment: Alignment.center,
                      cellTextAlign: TextAlign.center,
                    ),
                  ],
                  valueProviders: {
                    'wilayah': (r) => r.wilayah,
                    'pdrb_adhk': (r) => r.pdrbAdhk,
                    'pe': (r) => r.pe,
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
              Padding(
                padding: const EdgeInsets.only(top: 3, left: 14, right: 6),
                child: Text(
                  '${thn1.isNotEmpty ? 'Tahun $thn1 merupakan angka sementara.\n' : ''}'
                  '${thn2.isNotEmpty ? 'Tahun $thn2 merupakan angka sangat sementara.\n' : ''}'
                  'Pertumbuhan Ekonomi dihitung dari laju Pertumbuhan PDRB ADHK. '
                  'Untuk kota dengan Industri Migas PDRB ADHK yang digunakan adalah PDRB ADHK Dengan Migas.',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 6, right: 6, bottom: 10),
                child: Text(
                  'Sumber Data : BPS Kabupaten Cilacap, BPS Provinsi Jawa Tengah',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: SpeedDial(
        icon: Icons.bar_chart_sharp,
        visible: true,
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        activeIcon: Icons.close,
        buttonSize: const Size(50, 50),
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
                  child: const BodyGrafikPdrbadhkKabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'PDRB ADHK',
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
                  child: const BodyGrafikPertumbEkonomiKabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'Pertumbuhan Ekonomi',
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
