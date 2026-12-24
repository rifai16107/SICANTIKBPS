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

class _TrwadhbKabkotRow {
  final String id;
  final String wilayah;
  final List<double?> values;
  final bool isSummary;

  const _TrwadhbKabkotRow({
    required this.id,
    required this.wilayah,
    required this.values,
    this.isSummary = false,
  });
}

class TrwlajuccKabkotC extends StatefulWidget {
  const TrwlajuccKabkotC({super.key});

  @override
  State<TrwlajuccKabkotC> createState() => _TrwlajuccKabkotCState();
}

class _TrwlajuccKabkotCState extends State<TrwlajuccKabkotC> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  late final Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  Future<List<Data>> fetchData() async {
    var url = Uri.parse('https://bps-3301-asap.my.id/api/trwlajucc-kabkot');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      var cokk = jsonDecode(response.body);
      return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
    } else {
      throw Exception('Unexpected error occured!');
    }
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

  String _sanitizeFileToken(String value) {
    return value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').trim();
  }

  String _resolveYearToken(List<Data> items) {
    if (items.isEmpty) return '';
    for (final item in items) {
      final raw = item.tahun.trim();
      if (raw.isEmpty) continue;
      final sub = raw.length >= 14 ? raw.substring(10, 14) : raw;
      final cleaned = _sanitizeFileToken(sub);
      if (cleaned.isNotEmpty) return cleaned;
    }
    return '';
  }

  String _formatWilayahWithCode(int index, Data item) {
    final rawWilayah = item.wilayah.trim();
    if (index == 35 || rawWilayah.toLowerCase().contains('jawa tengah')) {
      return rawWilayah.isNotEmpty ? rawWilayah : '33. Jawa Tengah';
    }
    final code = index < 29
        ? (index + 1).toString().padLeft(2, '0')
        : (71 + (index - 29)).toString();
    if (rawWilayah.startsWith('$code.') || rawWilayah.startsWith('$code ')) {
      return rawWilayah;
    }
    return '$code. $rawWilayah';
  }

  List<_TrwadhbKabkotRow> _buildRows(List<Data> items) {
    final count = items.length < 36 ? items.length : 36;
    return List.generate(count, (i) {
      final item = items[i];
      final label = _formatWilayahWithCode(i, item);
      final isSummary = i == 35 || label.toLowerCase().contains('jawa tengah');
      return _TrwadhbKabkotRow(
        id: 'row_$i',
        wilayah: label,
        isSummary: isSummary,
        values: [
          _parseNullableDouble(item.trw1_n3),
          _parseNullableDouble(item.trw2_n3),
          _parseNullableDouble(item.trw3_n3),
          _parseNullableDouble(item.trw4_n3),
          _parseNullableDouble(item.total_n3),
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
        softWrap: false,
        maxLines: 2,
        overflow: TextOverflow.visible,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12.5,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildKeteranganFootnote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
      decoration: const BoxDecoration(
        color: Color(0xFFF5FAFF),
        border: Border(
          top: BorderSide(color: Color(0xFF90CAF9), width: 1),
        ),
      ),
      child: Table(
        columnWidths: const {
          0: IntrinsicColumnWidth(),
          1: FlexColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.top,
        children: [
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.all(3),
                child: const Text(
                  'Keterangan:',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox.shrink(),
            ],
          ),
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0),
                child: const Text(
                  '*     :',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0),
                child: const Text(
                  'Angka Sementara.',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'Roboto',
                    color: Colors.black,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0),
                child: const Text(
                  '**   :',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0),
                child: const Text(
                  'Angka Sangat Sementara.',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'Roboto',
                    color: Colors.black,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final wilayahWidth = (screenWidth * 0.42).clamp(170.0, 340.0);
    final dataColWidth = (screenWidth * 0.25).clamp(100.0, 150.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder<List<Data>>(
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

          final allItems = snapshot.data ?? const <Data>[];
          if (allItems.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final yearToken = _resolveYearToken(allItems);
          final exportFileName = yearToken.isNotEmpty
              ? 'trwlajucc_kabkot_$yearToken'
              : 'trwlajucc_kabkot';
          final rows = _buildRows(allItems);

          const headers = ['Trw 1', 'Trw 2', 'Trw 3', 'Trw 4', 'Jumlah'];

          final columns = <AdaptiveTableColumn<_TrwadhbKabkotRow>>[
            AdaptiveTableColumn<_TrwadhbKabkotRow>(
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
            for (int i = 0; i < headers.length; i++)
              AdaptiveTableColumn<_TrwadhbKabkotRow>(
                id: 'col_$i',
                title: headers[i],
                width: dataColWidth,
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(headers[i]),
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

          final valueProviders = <String, Object? Function(_TrwadhbKabkotRow)>{
            'wilayah': (r) => r.wilayah,
            for (int i = 0; i < headers.length; i++)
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
                    child: AdaptiveTableLayout<_TrwadhbKabkotRow>(
                      key: ValueKey('trwadhb_kabkot_$yearToken'),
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
              _buildKeteranganFootnote(),
            ],
          );
        },
      ),
    );
  }
}

class Data {
  final int id;
  final String wilayah;
  final String trw1_n3;
  final String trw2_n3;
  final String trw3_n3;
  final String trw4_n3;
  final String total_n3;
  final String tahun;

  Data({
    required this.id,
    required this.wilayah,
    required this.trw1_n3,
    required this.trw2_n3,
    required this.trw3_n3,
    required this.trw4_n3,
    required this.total_n3,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      wilayah: json['wilayah'],
      trw1_n3: json['trw1_n3'],
      trw2_n3: json['trw2_n3'],
      trw3_n3: json['trw3_n3'],
      trw4_n3: json['trw4_n3'],
      total_n3: json['total_n3'],
      tahun: json['tahun'],
    );
  }
}