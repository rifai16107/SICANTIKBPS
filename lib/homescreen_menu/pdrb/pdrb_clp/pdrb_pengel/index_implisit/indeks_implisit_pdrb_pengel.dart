// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_pdrb_pengeldislain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _IndeksImplisitRow {
  final String kode;
  final String komponen;
  final List<double?> values;
  final bool isSummary;

  const _IndeksImplisitRow({
    required this.kode,
    required this.komponen,
    required this.values,
    this.isSummary = false,
  });
}

class IndeksImplisitPdrbPengel extends StatefulWidget {
  const IndeksImplisitPdrbPengel({super.key});

  @override
  State<IndeksImplisitPdrbPengel> createState() => _IndeksImplisitPdrbPengelState();
}

class _IndeksImplisitPdrbPengelState extends State<IndeksImplisitPdrbPengel> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryPdrbPengelDislain _repositoryPdrb =
      RepositoryPdrbPengelDislain();
  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _repositoryPdrb.getData().then(
      (value) => value is List ? List<dynamic>.from(value) : <dynamic>[],
    );
  }

  String _readField(dynamic item, String key) {
    if (item == null) return '';
    if (item is Map) {
      return (item[key] ?? '').toString().trim();
    }
    try {
      switch (key) {
        case 'tahun':
          return (item.tahun ?? '').toString().trim();
        case 'kons_ruta':
          return (item.kons_ruta ?? '0').toString().trim();
        case 'kons_lnprt':
          return (item.kons_lnprt ?? '0').toString().trim();
        case 'kons_pem':
          return (item.kons_pem ?? '0').toString().trim();
        case 'pmtb':
          return (item.pmtb ?? '0').toString().trim();
        case 'inventori':
          return (item.inventori ?? '').toString().trim();
        case 'ekspor':
          return (item.ekspor ?? '').toString().trim();
        case 'total':
          return (item.total ?? '0').toString().trim();
      }
    } catch (_) {}
    return '';
  }

  double _parseDouble(dynamic raw) {
    final cleaned = (raw ?? '0').toString().replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  double? _parseNullableDouble(dynamic raw) {
    final str = (raw ?? '').toString().trim();
    if (str.isEmpty ||
        str == '-' ||
        str == '—' ||
        str.toLowerCase() == 'n/a' ||
        str.toLowerCase() == 'null') {
      return null;
    }
    final cleaned = str.replaceAll(',', '').trim();
    return double.tryParse(cleaned);
  }

  String _formatCellValue(double? value, {required bool naWhenMissing}) {
    if (value == null) return naWhenMissing ? 'n/a' : '0.00';
    if (naWhenMissing && value == 0.0) return 'n/a';
    return Format.convertTo(value, 2);
  }

  String _parseYearToken(String rawTahun, String fallback) {
    final match = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(rawTahun);
    if (match != null) return match.group(0)!;
    return rawTahun.isNotEmpty ? rawTahun : fallback;
  }

  // 5 series data ordered from index 14, 13, 12, 11, 10.
  List<dynamic> _orderedItems(List<dynamic> items) {
    const indices = [14, 13, 12, 11, 10];
    return indices.map((i) {
      if (i < items.length) return items[i];
      return items.last;
    }).toList();
  }

  List<String> _extractYears(List<dynamic> ordered) {
    return List.generate(ordered.length, (i) {
      final raw = _readField(ordered[i], 'tahun');
      return _parseYearToken(raw, 'Thn ${i + 1}');
    });
  }

  String _sanitizeFileToken(String value) {
    return value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').trim();
  }

  String _buildExportFileName(List<String> years) {
    final tahun1 = _sanitizeFileToken(years.isNotEmpty ? years.first : '');
    final tahun5 = _sanitizeFileToken(years.length > 4 ? years.last : '');
    if (tahun1.isNotEmpty && tahun5.isNotEmpty) {
      return 'indeks_implisit_pdrb_pengel_${tahun1}_$tahun5';
    }
    if (tahun1.isNotEmpty) {
      return 'indeks_implisit_pdrb_pengel_$tahun1';
    }
    return 'indeks_implisit_pdrb_pengel';
  }

  List<_IndeksImplisitRow> _buildRows(List<dynamic> ordered) {
    const specs = [
      ('KONS_RUTA', 'Pengeluaran Konsumsi Rumahtangga', 'kons_ruta', false),
      ('KONS_LNPRT', 'Pengeluaran Konsumsi LNPRT', 'kons_lnprt', false),
      ('KONS_PEM', 'Pengeluaran Konsumsi Pemerintah', 'kons_pem', false),
      ('PMTB', 'Pembentukan Modal Tetap Bruto', 'pmtb', false),
      ('INVENTORI', 'Perubahan Inventori', 'inventori', true),
      ('EKSPOR', 'Net Ekspor', 'ekspor', true),
    ];

    final rows = specs.map((spec) {
      final (kode, nama, field, naWhenMissing) = spec;
      return _IndeksImplisitRow(
        kode: kode,
        komponen: nama,
        values: ordered.map((item) {
          final raw = _readField(item, field);
          if (naWhenMissing) {
            final parsed = _parseNullableDouble(raw);
            return (parsed == null || parsed == 0.0) ? null : parsed;
          }
          return _parseDouble(raw);
        }).toList(),
      );
    }).toList();

    rows.add(
      _IndeksImplisitRow(
        kode: 'TOTAL',
        komponen: 'PDRB Pengeluaran',
        values: ordered
            .map((item) => _parseDouble(_readField(item, 'total')))
            .toList(),
        isSummary: true,
      ),
    );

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

    return Scaffold(
      body: FutureBuilder<List<dynamic>>(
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

          final isipdrb = snapshot.data ?? const <dynamic>[];
          if (isipdrb.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final ordered = _orderedItems(isipdrb);
          final years = _extractYears(ordered);
          final String exportFileName = _buildExportFileName(years);
          final rows = _buildRows(ordered);

          final tahun4 = years.length > 3 ? years[3] : '';
          final tahun5 = years.length > 4 ? years[4] : '';

          final columns = <AdaptiveTableColumn<_IndeksImplisitRow>>[
            AdaptiveTableColumn<_IndeksImplisitRow>(
              id: 'komponen_pengeluaran',
              title: 'Komponen Pengeluaran',
              width: screenWidth * 0.50,
              pin: ColumnPin.start,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Komponen\nPengeluaran'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  row.komponen,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: row.isSummary ? FontWeight.bold : FontWeight.normal,
                    fontSize: row.isSummary ? 12.5 : 12,
                    color: const Color.fromARGB(255, 17, 17, 17),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < years.length; i++)
              AdaptiveTableColumn<_IndeksImplisitRow>(
                id: 'tahun_${years[i]}_$i',
                title: years[i],
                width: screenWidth * 0.34,
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(years[i]),
                valueFormatter: (v) {
                  if (v == null) return 'n/a';
                  return Format.convertTo(v as double, 2);
                },
                cellBuilder: (_, row) {
                  final naWhenMissing =
                      row.kode == 'INVENTORI' || row.kode == 'EKSPOR';
                  final displayText = _formatCellValue(
                    row.values[i],
                    naWhenMissing: naWhenMissing,
                  );
                  return Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      displayText,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: row.isSummary
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: row.isSummary ? 12 : 11.5,
                        color: const Color.fromARGB(255, 17, 17, 17),
                      ),
                    ),
                  );
                },
              ),
          ];

          final valueProviders = <String, Object? Function(_IndeksImplisitRow)>{
            'komponen_pengeluaran': (r) => r.komponen,
            for (int i = 0; i < years.length; i++)
              'tahun_${years[i]}_$i': (r) => r.values[i],
          };

          const double tableHeaderHeight = 40;
          const double tableRowHeight = 38;
          const double toolbarAndPadding = 130;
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
                    child: AdaptiveTableLayout<_IndeksImplisitRow>(
                      key: ValueKey('indeks_implisit_pdrb_${years.join("_")}'),
                      items: rows,
                      rowKey: (row) => row.kode,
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
                      theme:
                          AdaptiveTableTheme.light(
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Text(
                    'Tahun $tahun4 merupakan angka sementara\n'
                    'Tahun $tahun5 merupakan angka sangat sementara',
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.normal,
                    ),
                    textAlign: TextAlign.left,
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