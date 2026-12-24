// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

// Laju Pertumbuhan PDRB Pengeluaran Triwulanan y-on-y (C)

class RepositoryLajuadhkPengelTrwC {
  static const _url = 'https://bps-3301-asap.my.id/api/pdrb-trw-pengel-laju';

  Future<List<ModelLajuadhkPengelTrwC>> getData() async {
    final res = await http.get(Uri.parse(_url));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat data Laju PDRB (${res.statusCode}).');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final list = decoded['data'] as List? ?? const [];
    return list
        .map((e) => ModelLajuadhkPengelTrwC.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class ModelLajuadhkPengelTrwC {
  final int id;
  final String komponen;
  final String yy_trw1;
  final String yy_trw2;
  final String yy_trw3;
  final String yy_trw4;
  final String yy_total;
  final String tahun;

  ModelLajuadhkPengelTrwC({
    required this.id,
    required this.komponen,
    required this.yy_trw1,
    required this.yy_trw2,
    required this.yy_trw3,
    required this.yy_trw4,
    required this.yy_total,
    required this.tahun,
  });

  factory ModelLajuadhkPengelTrwC.fromJson(Map<String, dynamic> json) {
    String s(String k) => json[k]?.toString() ?? '';
    return ModelLajuadhkPengelTrwC(
      id: int.tryParse(s('id')) ?? 0,
      komponen: s('komponen'),
      yy_trw1: s('yy_trw1'),
      yy_trw2: s('yy_trw2'),
      yy_trw3: s('yy_trw3'),
      yy_trw4: s('yy_trw4'),
      yy_total: s('yy_total'),
      tahun: s('tahun'),
    );
  }
}

class _PdrbTrwRow {
  final String id;
  final String komponen;
  final List<double?> values;
  final bool isSummary;

  const _PdrbTrwRow({
    required this.id,
    required this.komponen,
    required this.values,
    this.isSummary = false,
  });
}

class LajuadhkyyPengelTrwC extends StatefulWidget {
  const LajuadhkyyPengelTrwC({super.key});

  @override
  State<LajuadhkyyPengelTrwC> createState() => _LajuadhkyyPengelTrwCState();
}

class _LajuadhkyyPengelTrwCState extends State<LajuadhkyyPengelTrwC> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryLajuadhkPengelTrwC _repository =
      RepositoryLajuadhkPengelTrwC();
  late final Future<List<ModelLajuadhkPengelTrwC>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _repository.getData();
  }

  double? _parseNullableDouble(String raw, {bool treatZeroAsMissing = false}) {
    final trimmed = raw.replaceAll('\u00A0', ' ').trim();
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

  String _parseYearToken(String rawTahun, String fallback) {
    final match = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(rawTahun.trim());
    if (match != null) return match.group(0)!;
    final trimmed = rawTahun.trim();
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  String _sanitizeFileToken(String value) {
    return value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').trim();
  }

  List<ModelLajuadhkPengelTrwC> _sliceRows(
    List<ModelLajuadhkPengelTrwC> items,
  ) {
    if (items.isEmpty) return const [];

    ModelLajuadhkPengelTrwC? matchByName(List<String> keywords) {
      for (final item in items) {
        final name = item.komponen.toLowerCase();
        if (keywords.any((k) => name.contains(k))) return item;
      }
      return null;
    }

    // Order rows explicitly:
    // 0: Konsumsi Rumah Tangga
    // 1: Konsumsi Akhir LNPRT
    // 2: Konsumsi Akhir Pemerintah
    // 3: PMTB (Pembentukan Modal Tetap Bruto)
    // 4: Lainnya
    // 5: PDRB
    final first =
        matchByName(['rumah tangga']) ??
        (items.length > 1 ? items[1] : items.first);
    final lnprt = matchByName(['lnprt']);
    final gov = matchByName(['pemerintah']);
    final pmtb = matchByName(['pmtb', 'pembentukan modal tetap bruto']);
    final other = matchByName(['lainnya', 'net ekspor', 'ekspor']);
    final last = matchByName(['pdrb']) ?? items.last;

    final ordered = <ModelLajuadhkPengelTrwC>[
      first,
      if (lnprt != null) lnprt,
      if (gov != null) gov,
      if (pmtb != null) pmtb,
      if (other != null) other,
      last,
    ];

    if (ordered.length < 2) {
      final start = items.length > 1 ? 1 : 0;
      return List.generate(6, (i) {
        final idx = start + i;
        return idx < items.length ? items[idx] : items.last;
      });
    }

    return ordered;
  }

  String _resolveYear(List<ModelLajuadhkPengelTrwC> allItems) {
    if (allItems.isNotEmpty) {
      final raw = allItems.first.tahun;
      final token = _sanitizeFileToken(_parseYearToken(raw, ''));
      if (token.isNotEmpty) return token;
    }
    return '2026';
  }

  List<_PdrbTrwRow> _buildRows(List<ModelLajuadhkPengelTrwC> slice) {
    const fallbackLabels = [
      'Konsumsi Akhir Rumah Tangga',
      'Konsumsi Akhir LNPRT',
      'Konsumsi Akhir Pemerintah',
      'PMTB',
      'Lainnya',
      'PDRB',
    ];

    return List.generate(slice.length, (i) {
      final item = slice[i];
      final rawLabel = item.komponen.trim();
      final String label;
      if (i == 0) {
        label = rawLabel.isNotEmpty ? rawLabel : 'Konsumsi Akhir Rumah Tangga';
      } else if (i == 3) {
        label = rawLabel.isNotEmpty ? rawLabel : 'PMTB';
      } else if (i == slice.length - 1) {
        label = 'PDRB';
      } else {
        label = rawLabel.isNotEmpty
            ? rawLabel
            : (i < fallbackLabels.length
                ? fallbackLabels[i]
                : 'Komponen ${i + 1}');
      }

      final isSummary =
          i == slice.length - 1 ||
          label.toLowerCase().contains('total') ||
          label.toLowerCase().contains('pdrb');
      return _PdrbTrwRow(
        id: 'row_$i',
        komponen: label,
        isSummary: isSummary,
        values: [
          _parseNullableDouble(item.yy_trw1),
          _parseNullableDouble(item.yy_trw2),
          _parseNullableDouble(item.yy_trw3),
          _parseNullableDouble(item.yy_trw4),
          _parseNullableDouble(item.yy_total),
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
    final komponenWidth = (screenWidth * 0.42).clamp(180.0, 300.0);
    final dataColWidth = (screenWidth * 0.28).clamp(120.0, 200.0);

    return Scaffold(
      body: FutureBuilder<List<ModelLajuadhkPengelTrwC>>(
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

          final allItems = snapshot.data ?? const <ModelLajuadhkPengelTrwC>[];
          if (allItems.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _resolveYear(allItems);
          final exportFileName = 'laju_pdrb_trw_pengel_y_on_y_$year';
          final slice = _sliceRows(allItems);
          final rows = _buildRows(slice);

          const periodLabels = ['Trw 1', 'Trw 2', 'Trw 3', 'Trw 4', 'Total'];

          final columns = <AdaptiveTableColumn<_PdrbTrwRow>>[
            AdaptiveTableColumn<_PdrbTrwRow>(
              id: 'komponen',
              title: 'Komponen',
              width: komponenWidth,
              pin: ColumnPin.start,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Komponen'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  row.komponen,
                  maxLines: 2,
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
            for (int i = 0; i < periodLabels.length; i++)
              AdaptiveTableColumn<_PdrbTrwRow>(
                id: 'col_$i',
                title: periodLabels[i],
                width: dataColWidth,
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(periodLabels[i]),
                valueFormatter: (v) => _formatCellValue(v as double?),
                cellBuilder: (_, row) => Container(
                  alignment: i == 3 ? Alignment.center : Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    _formatCellValue(row.values[i]),
                    textAlign: i == 3 ? TextAlign.center : TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight:
                          row.isSummary ? FontWeight.bold : FontWeight.normal,
                      fontSize: row.isSummary ? 12 : 11.5,
                      color: const Color.fromARGB(255, 17, 17, 17),
                    ),
                  ),
                ),
              ),
          ];

          final valueProviders = <String, Object? Function(_PdrbTrwRow)>{
            'komponen': (r) => r.komponen,
            for (int i = 0; i < periodLabels.length; i++)
              'col_$i': (r) => r.values[i],
          };

          const double tableHeaderHeight = 45;
          const double tableRowHeight = 45;
          const double toolbarAndPadding = 68;
          final double tableHeight =
              tableHeaderHeight + (rows.length * tableRowHeight) + toolbarAndPadding;

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: tableHeight,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(menuPadding: EdgeInsets.zero),
                    child: Theme(
                      data: Theme.of(scaffoldContext).copyWith(
                        cardTheme: const CardThemeData(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                        ),
                      ),
                      child: AdaptiveTableLayout<_PdrbTrwRow>(
                        key: ValueKey('laju_pdrb_trw_pengel_y_on_y_$year'),
                        items: rows,
                        rowKey: (row) => row.id,
                        layoutMode: TableLayoutMode.table,
                        fillHeight: false,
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
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Text(
                    'Keterangan:\n'
                    '* : Angka Sementara.\n'
                    '** : Angka Sangat Sementara.\n'
                    'y-on-y : Pertumbuhan PDRB pada triwulan tertentu dibandingkan dengan triwulan yang sama pada tahun sebelumnya.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}