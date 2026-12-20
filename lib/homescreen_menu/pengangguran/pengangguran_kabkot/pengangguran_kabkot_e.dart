// ignore_for_file: camel_case_types, prefer_doubleerpolation_to_compose_strings, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/body_grafik_tpak_kabkota.dart';
import 'package:bps_cilacap/homescreen_menu/pengangguran/pengangguran_kabkot/body_grafik_tpt_kabkota.dart';
import 'package:bps_cilacap/restAPI/repository_pengangguran_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _PengangguranKabkotRow {
  final String wilayah;
  final double tpak;
  final double tpt;
  final String tahun;
  final bool isSummary;

  const _PengangguranKabkotRow({
    required this.wilayah,
    required this.tpak,
    required this.tpt,
    required this.tahun,
    this.isSummary = false,
  });
}

class PengangguranKabkotE extends StatefulWidget {
  const PengangguranKabkotE({Key? key}) : super(key: key);

  @override
  State<PengangguranKabkotE> createState() => _PengangguranKabkotEState();
}

RepositoryPengangguranKabkot PengangguranKabkot =
    RepositoryPengangguranKabkot();

class _PengangguranKabkotEState extends State<PengangguranKabkotE> {
  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _fabLavender = Color(0xFFEDE7F6);

  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = PengangguranKabkot.getData().then(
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
        case 'kab_kota':
          return (item.kab_kota ?? '').toString().trim();
        case 'tpak_n5':
          return (item.tpak_n5 ?? '0').toString().trim();
        case 'tpt_n5':
          return (item.tpt_n5 ?? '0').toString().trim();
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
      if (rawTahun.length >= 24) return rawTahun.substring(20, 24);

      final years = RegExp(r'\b(?:19|20)\d{2}\b')
          .allMatches(rawTahun)
          .map((m) => m.group(0)!)
          .toList();
      if (years.length >= 5) return years[4]; // 5 th year (2026)
      if (years.isNotEmpty) return years.first;

      final rawCreated = _readField(item, 'created_at');
      final createdMatch = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(rawCreated);
      if (createdMatch != null) return createdMatch.group(0)!;
    }
    return '';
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
    return '    $trimmed';
  }

  List<_PengangguranKabkotRow> _mapRows(
    List<dynamic> rawList,
    String fallbackYear,
  ) {
    final List<_PengangguranKabkotRow> rows = [];
    final int kabkotCount = rawList.length >= 35 ? 35 : rawList.length;

    for (int i = 0; i < kabkotCount; i++) {
      final item = rawList[i];
      final itemYear = _readField(item, 'tahun');
      rows.add(
        _PengangguranKabkotRow(
          wilayah: _formatWilayahLabel(i, _readField(item, 'kab_kota')),
          tpak: _parseValue(_readField(item, 'tpak_n5')),
          tpt: _parseValue(_readField(item, 'tpt_n5')),
          tahun: itemYear.isNotEmpty ? itemYear : fallbackYear,
        ),
      );
    }

    if (rawList.length >= 36) {
      final prov = rawList[35];
      final provYear = _readField(prov, 'tahun');
      rows.add(
        _PengangguranKabkotRow(
          wilayah: _formatWilayahLabel(35, _readField(prov, 'kab_kota')),
          tpak: _parseValue(_readField(prov, 'tpak_n5')),
          tpt: _parseValue(_readField(prov, 'tpt_n5')),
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
        xml = xml.replaceAllMapped(
          RegExp(r'formatCode="([^"]*)"'),
          (m) {
            final cleaned = m.group(1)!.replaceAll(decimalFormatCodeRegex, '0.00');
            return 'formatCode="$cleaned"';
          },
        );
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

  void _openChartPage(Widget page) {
    Navigator.push(
      context,
      CustomPageRoute(
        child: page,
        direction: AxisDirection.left,
      ),
    );
  }

  Widget _centeredHeader(String title, {double leftPadding = 0}) {
    return Padding(
      padding: EdgeInsets.only(left: leftPadding),
      child: Center(
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  AdaptiveTableColumn<_PengangguranKabkotRow> _numCol(
    String id,
    String title,
    double width,
    double Function(_PengangguranKabkotRow) getter,
  ) {
    return AdaptiveTableColumn<_PengangguranKabkotRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _centeredHeader(title),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, 2),
      cellBuilder: (_, row) {
        final isBold = row.isSummary;
        return Align(
          alignment: Alignment.centerRight,
          child: Text(
            Format.convertTo(getter(row), 2),
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: 12.5,
              color: const Color.fromARGB(255, 17, 17, 17),
            ),
          ),
        );
      },
    );
  }

  SpeedDialChild _chartDialChild({
    required String label,
    required Widget page,
  }) {
    return SpeedDialChild(
      backgroundColor: _fabLavender,
      foregroundColor: _bluePrimary,
      elevation: 3,
      child: const Icon(Icons.bar_chart_rounded, size: 20),
      onTap: () => _openChartPage(page),
      label: label,
      labelBackgroundColor: Colors.black87,
      labelStyle: const TextStyle(color: Colors.white, fontSize: 10.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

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
          if (rawList.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _extractYear(rawList);
          final rows = _mapRows(rawList, year);
          final String exportFileName = year.isNotEmpty
              ? 'pengangguran_kabkot_tpak_tpt_$year'
              : 'pengangguran_kabkot_tpak_tpt';
          final double tableHeight = (screenHeight * 0.65).clamp(280.0, 420.0);

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                SizedBox(
                  height: tableHeight,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const double horizontalBleed = 24.0;
                      final double tableWidth =
                          constraints.maxWidth + horizontalBleed;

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
                            child: PopupMenuTheme(
                              data: const PopupMenuThemeData(
                                menuPadding: EdgeInsets.zero,
                              ),
                              child: AdaptiveTableLayout<_PengangguranKabkotRow>(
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
                                theme: AdaptiveTableTheme.light(
                                  scaffoldContext,
                                  accentColor: _bluePrimary,
                                ).copyWith(
                                  cardMargin: EdgeInsets.zero,
                                  headerBackgroundColor: _bluePrimary,
                                  headerTextStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.white,
                                  ),
                                  rowBackgroundColor: const Color(0xFFF5FAFF),
                                  alternateRowBackgroundColor: const Color(
                                    0xFFE3F2FD,
                                  ),
                                  useAlternateRows: true,
                                ),
                                columns: [
                                  AdaptiveTableColumn<_PengangguranKabkotRow>(
                                    id: 'wilayah',
                                    title: 'Kabupaten/Kota',
                                    width: tableWidth * 0.44,
                                    pin: ColumnPin.start,
                                    alignment: TableColumnAlignment.center,
                                    headerBuilder: (_) =>
                                        _centeredHeader('Kabupaten/\nKota'),
                                    cellBuilder: (_, row) {
                                      return Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          row.wilayah,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: row.isSummary
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: 13,
                                            color: const Color.fromARGB(
                                              255,
                                              17,
                                              17,
                                              17,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  _numCol(
                                    'tpak',
                                    'TPAK',
                                    tableWidth * 0.28,
                                    (r) => r.tpak,
                                  ),
                                  _numCol(
                                    'tpt',
                                    'TPT',
                                    tableWidth * 0.30,
                                    (r) => r.tpt,
                                  ),
                                ],
                                valueProviders: {
                                  'wilayah': (r) => r.wilayah,
                                  'tpak': (r) => r.tpak,
                                  'tpt': (r) => r.tpt,
                                },
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                  child: const Text(
                    'Sumber Data : Survei Angkatan Kerja Nasional (SAKERNAS)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: SpeedDial(
          mini: true,
          elevation: 3,
          backgroundColor: _fabLavender,
          foregroundColor: _bluePrimary,
          activeBackgroundColor: const Color(0xFFD6CEF2),
          activeForegroundColor: _bluePrimary,
          direction: SpeedDialDirection.up,
          closeManually: false,
          children: [
            _chartDialChild(
              label: 'TPAK Kab/Kot',
              page: const BodyGrafikTpakKabkot(),
            ),
            _chartDialChild(
              label: 'TPT Kab/Kot',
              page: const BodyGrafikTptKabkot(),
            ),
          ],
          child: const Icon(Icons.bar_chart_rounded, size: 32),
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