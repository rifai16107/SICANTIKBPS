// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_pertanian_horti_semusim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _HortiSemusimRow {
  final String id;
  final String jenisTanaman;
  final String satuan;
  final List<double> values;

  const _HortiSemusimRow({
    required this.id,
    required this.jenisTanaman,
    required this.satuan,
    required this.values,
  });
}

class PertanianHortiSemusimB extends StatefulWidget {
  const PertanianHortiSemusimB({super.key});

  @override
  State<PertanianHortiSemusimB> createState() => _PertanianHortiSemusimBState();
}

class _PertanianHortiSemusimBState extends State<PertanianHortiSemusimB> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryPertanianHortiSemusim _repository =
      RepositoryPertanianHortiSemusim();
  late final Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _repository.getData();
  }

  double _parseDouble(dynamic raw) {
    final str = (raw ?? '').toString();
    var s = str.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), '').trim();
    if (s.isEmpty) return 0.0;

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
    return double.tryParse(s) ?? 0.0;
  }

  String _safeSub(String raw, int start, int end, String fallback) {
    if (raw.length >= end) return raw.substring(start, end);
    if (raw.length > start) return raw.substring(start);
    return fallback;
  }

  // Rows 1–26 (index 0–25)
  List<_HortiSemusimRow> _buildRows(List items) {
    if (items.isEmpty) return const [];
    final slice = items.sublist(0, items.length.clamp(0, 26));

    return List.generate(slice.length, (i) {
      final item = slice[i];
      return _HortiSemusimRow(
        id: 'row_$i',
        jenisTanaman: '  ${i + 1}. ${item.jenis_tanaman}',
        satuan: (item.produksi_satuan ?? '').toString().trim(),
        values: [
          _parseDouble(item.prod_thn1),
          _parseDouble(item.prod_thn2),
          _parseDouble(item.prod_thn3),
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
        for (int i = 2; i < cols.length; i++) {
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
    final firstTwoColsRegex = RegExp(r'\br="[AB]\d+"');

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
          if (firstTwoColsRegex.hasMatch(attrs) ||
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
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final tanamanWidth = (screenWidth * 0.48).clamp(180.0, 290.0);
    final satuanWidth = (screenWidth * 0.28).clamp(100.0, 170.0);

    return Scaffold(
      body: FutureBuilder(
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

          final allItems = snapshot.data as List? ?? const [];
          if (allItems.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final rawTahun = (allItems[0].tahun ?? '').toString();
          final thn1 = _safeSub(rawTahun, 0, 4, 'Thn 1');
          final thn2 = _safeSub(rawTahun, 5, 9, 'Thn 2');
          final thn3 = _safeSub(rawTahun, 10, 14, 'Thn 3');

          final year1Clean = thn1.replaceAll(RegExp(r'[^0-9]'), '');
          final year3Clean = thn3.replaceAll(RegExp(r'[^0-9]'), '');
          final yearRange = (year1Clean.isNotEmpty && year3Clean.isNotEmpty)
              ? '${year1Clean}_$year3Clean'
              : (year3Clean.isNotEmpty ? year3Clean : year1Clean);

          final exportFileName = yearRange.isNotEmpty
              ? 'produksi_pertanian_horti_semusim_$yearRange'
              : 'produksi_pertanian_horti_semusim';

          final rows = _buildRows(allItems);

          final colHeaders = [thn1, thn2, thn3];
          final yearWidths = [
            (screenWidth * 0.24).clamp(90.0, 160.0),
            (screenWidth * 0.24).clamp(90.0, 160.0),
            (screenWidth * 0.24).clamp(90.0, 160.0),
          ];

          final columns = <AdaptiveTableColumn<_HortiSemusimRow>>[
            AdaptiveTableColumn<_HortiSemusimRow>(
              id: 'jenis_tanaman',
              title: 'Jenis Tanaman',
              width: tanamanWidth,
              pin: ColumnPin.start,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Jenis Tanaman'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  row.jenisTanaman,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                    color: Color.fromARGB(255, 17, 17, 17),
                  ),
                ),
              ),
            ),
            AdaptiveTableColumn<_HortiSemusimRow>(
              id: 'satuan',
              title: 'Satuan',
              width: satuanWidth,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Satuan'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  row.satuan,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                    color: Color.fromARGB(255, 17, 17, 17),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < colHeaders.length; i++)
              AdaptiveTableColumn<_HortiSemusimRow>(
                id: 'col_$i',
                title: colHeaders[i],
                width: yearWidths[i],
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(colHeaders[i]),
                valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, 0),
                cellBuilder: (_, row) => Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    Format.convertTo(row.values[i], 0),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.normal,
                      fontSize: 12.0,
                      color: Color.fromARGB(255, 17, 17, 17),
                    ),
                  ),
                ),
              ),
          ];

          final valueProviders = <String, Object? Function(_HortiSemusimRow)>{
            'jenis_tanaman': (r) => r.jenisTanaman,
            'satuan': (r) => r.satuan,
            for (int i = 0; i < colHeaders.length; i++)
              'col_$i': (r) => r.values[i],
          };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PopupMenuTheme(
                  data: const PopupMenuThemeData(menuPadding: EdgeInsets.zero),
                  child: AdaptiveTableLayout<_HortiSemusimRow>(
                    key: ValueKey(exportFileName),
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
                        fontSize: 12.5,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFF5FAFF),
                  border: Border(
                    top: BorderSide(color: Color(0xFF90CAF9), width: 1),
                  ),
                ),
                child: const Text(
                  'Sumber Data : BPS, Statistik Pertanian Hortikultura SPH-SBS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}