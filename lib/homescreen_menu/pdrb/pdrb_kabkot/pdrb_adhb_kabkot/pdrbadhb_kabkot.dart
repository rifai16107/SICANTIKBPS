// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_kabkot/pdrb_adhb_kabkot/body_grafik_pdrbadhb_kabkot.dart';
import 'package:bps_cilacap/restAPI/repository_pdrb_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _PdrbAdhbKabkotRow {
  final String id;
  final String wilayah;
  final List<double?> values;
  final bool isSummary;

  const _PdrbAdhbKabkotRow({
    required this.id,
    required this.wilayah,
    required this.values,
    this.isSummary = false,
  });
}

class PdrbAdhbKabkot extends StatefulWidget {
  const PdrbAdhbKabkot({super.key});

  @override
  State<PdrbAdhbKabkot> createState() => _PdrbAdhbKabkotState();
}

class _PdrbAdhbKabkotState extends State<PdrbAdhbKabkot> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryPdrbKabkot _repositorypdrb = RepositoryPdrbKabkot();
  late final Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _repositorypdrb.getData();
  }

  double? _parseNullableDouble(dynamic raw, {bool treatZeroAsMissing = false}) {
    if (raw == null) return null;
    if (raw is num) {
      final parsed = raw.toDouble();
      if (parsed.isNaN || parsed.isInfinite) return null;
      if (treatZeroAsMissing && parsed == 0.0) return null;
      return parsed;
    }

    final trimmed = raw.toString().replaceAll('\u00A0', ' ').trim();
    if (trimmed.isEmpty ||
        trimmed == '-' ||
        trimmed == '–' ||
        trimmed == '—' ||
        trimmed.toLowerCase() == 'null') {
      return null;
    }

    var s = trimmed.replaceAll(RegExp(r'\s+'), '');
    final hasDot = s.contains('.');
    final hasComma = s.contains(',');

    if (hasDot && hasComma) {
      final lastDot = s.lastIndexOf('.');
      final lastComma = s.lastIndexOf(',');
      if (lastComma > lastDot) {
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (hasComma) {
      final parts = s.split(',');
      if (parts.length == 2 && parts[1].length <= 3) {
        s = '${parts[0]}.${parts[1]}';
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (hasDot) {
      final parts = s.split('.');
      if (parts.length > 2 || (parts.length == 2 && parts[1].length == 3)) {
        s = s.replaceAll('.', '');
      }
    }

    s = s.replaceAll(RegExp(r'[^0-9.-]'), '');
    final parsed = double.tryParse(s);
    if (parsed == null) return null;
    if (treatZeroAsMissing && parsed == 0.0) return null;
    return parsed;
  }

  String _formatCellValue(double? value) {
    if (value == null) return '-';
    return Format.convertTo(value, 2);
  }

  String _extractYearSlice(String rawTahun, int start, int end) {
    final cleaned = rawTahun.trim();
    if (cleaned.length >= end) {
      return cleaned.substring(start, end).trim();
    }
    final matches = RegExp(r'(?:19|20)\d{2}').allMatches(cleaned).toList();
    final idx = start ~/ 5;
    if (idx < matches.length) {
      return matches[idx].group(0)!;
    }
    return '';
  }

  List<String> _resolveFiveYears(List items) {
    const defaults = ['2019', '2020', '2021', '2022', '2023'];
    if (items.isEmpty) return defaults;

    final rawTahun = (items.first.tahun ?? '').toString();
    final offsets = [(0, 4), (5, 9), (10, 14), (15, 19), (20, 24)];

    return List.generate(5, (i) {
      final (start, end) = offsets[i];
      final part = _extractYearSlice(rawTahun, start, end);
      if (part.isNotEmpty) return part;
      if (i < items.length) {
        final itemYear = _extractYearSlice(
          (items[i].tahun ?? '').toString(),
          0,
          4,
        );
        if (itemYear.isNotEmpty) return itemYear;
      }
      return defaults[i];
    });
  }

  String _sanitizeFileToken(String value) {
    return value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').trim();
  }

  String _formatWilayahWithCode(int index, dynamic item) {
    final rawWilayah = (item.wilayah ?? '').toString().trim();
    if (index == 35 || rawWilayah.toLowerCase().contains('jawa tengah')) {
      return rawWilayah.isNotEmpty ? rawWilayah : 'Jawa Tengah';
    }
    final code = index < 29
        ? (index + 1).toString().padLeft(2, '0')
        : (71 + (index - 29)).toString();
    if (rawWilayah.startsWith('$code.') || rawWilayah.startsWith('$code ')) {
      return rawWilayah;
    }
    return '$code. $rawWilayah';
  }

  List<_PdrbAdhbKabkotRow> _buildRows(List items) {
    final count = items.length < 36 ? items.length : 36;
    return List.generate(count, (i) {
      final item = items[i];
      final label = _formatWilayahWithCode(i, item);
      final isSummary = i == 35 || label.toLowerCase().contains('jawa tengah');
      return _PdrbAdhbKabkotRow(
        id: 'row_$i',
        wilayah: label,
        isSummary: isSummary,
        values: [
          _parseNullableDouble(item.pdrb_adhb1),
          _parseNullableDouble(item.pdrb_adhb2),
          _parseNullableDouble(item.pdrb_adhb3),
          _parseNullableDouble(item.pdrb_adhb4),
          _parseNullableDouble(item.pdrb_adhb5),
        ],
      );
    });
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

  Widget _headerCell(String title) {
    return Container(
      height: 36,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final wilayahWidth = (screenWidth * 0.56).clamp(210.0, 340.0);
    final dataColWidth = (screenWidth * 0.30).clamp(125.0, 210.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder<dynamic>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Database Error'));
          }

          final allItems = (snapshot.data as List?) ?? const [];
          if (allItems.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final years = _resolveFiveYears(allItems);
          final year1 = _sanitizeFileToken(years[0]);
          final year5 = _sanitizeFileToken(years[4]);
          final exportFileName = 'pdrb_kabkot_adhb_${year1}_$year5';
          final rows = _buildRows(allItems);

          final columns = <AdaptiveTableColumn<_PdrbAdhbKabkotRow>>[
            AdaptiveTableColumn<_PdrbAdhbKabkotRow>(
              id: 'wilayah',
              title: 'Kabupaten/Kota',
              width: wilayahWidth,
              pin: ColumnPin.start,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Kabupaten/Kota'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  row.wilayah,
                  softWrap: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight:
                        row.isSummary ? FontWeight.bold : FontWeight.normal,
                    fontSize: row.isSummary ? 12.5 : 12,
                    color: const Color.fromARGB(255, 17, 17, 17),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < years.length; i++)
              AdaptiveTableColumn<_PdrbAdhbKabkotRow>(
                id: 'col_$i',
                title: years[i],
                width: dataColWidth,
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(years[i]),
                valueFormatter: (v) => _formatCellValue(v as double?),
                cellBuilder: (_, row) => Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    _formatCellValue(row.values[i]),
                    textAlign: TextAlign.right,
                    softWrap: false,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontWeight:
                          row.isSummary ? FontWeight.bold : FontWeight.normal,
                      fontSize: row.isSummary ? 11.5 : 11,
                      color: const Color.fromARGB(255, 17, 17, 17),
                    ),
                  ),
                ),
              ),
          ];

          final valueProviders = <String, Object? Function(_PdrbAdhbKabkotRow)>{
            'wilayah': (r) => r.wilayah,
            for (int i = 0; i < years.length; i++)
              'col_$i': (r) => r.values[i],
          };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PopupMenuTheme(
                  data: const PopupMenuThemeData(menuPadding: EdgeInsets.zero),
                  child: Theme(
                    data: Theme.of(scaffoldContext).copyWith(
                      cardTheme: const CardThemeData(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                    ),
                    child: AdaptiveTableLayout<_PdrbAdhbKabkotRow>(
                      key: ValueKey('pdrb_kabkot_adhb_${year1}_$year5'),
                      items: rows,
                      rowKey: (row) => row.id,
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
                          fontSize: 13,
                          color: Colors.white,
                        ),
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                      columns: columns,
                      valueProviders: valueProviders,
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                decoration: const BoxDecoration(
                  color: Color(0xFFF5FAFF),
                  border: Border(
                    top: BorderSide(color: Color(0xFF90CAF9), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Sumber Data : BPS Provinsi Jawa Tengah',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: Color.fromARGB(255, 17, 17, 17),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FloatingActionButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          CustomPageRoute(
                            child: const BodyGrafikPdrbadhbKabkot(),
                            direction: AxisDirection.left,
                          ),
                        );
                      },
                      foregroundColor: Colors.blue,
                      mini: true,
                      child: const Icon(Icons.bar_chart_sharp),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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