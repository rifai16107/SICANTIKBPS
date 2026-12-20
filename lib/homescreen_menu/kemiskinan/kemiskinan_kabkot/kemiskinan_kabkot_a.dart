// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_kemiskinan_kota.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _KemiskinanKabkotRow {
  final String kabkota;
  final double pmk;
  final double p0;
  final double gk;
  final double p1;
  final double p2;
  final String tahun;
  final bool isSummary;

  const _KemiskinanKabkotRow({
    required this.kabkota,
    required this.pmk,
    required this.p0,
    required this.gk,
    required this.p1,
    required this.p2,
    required this.tahun,
    this.isSummary = false,
  });
}

class kemiskinanKabkotA extends StatefulWidget {
  const kemiskinanKabkotA({Key? key}) : super(key: key);

  @override
  State<kemiskinanKabkotA> createState() => _kemiskinanKabkotAState();
}

RepositoryKemiskinanKota repositoryKemiskinanKota = RepositoryKemiskinanKota();

class _kemiskinanKabkotAState extends State<kemiskinanKabkotA> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryKemiskinanKota.getData().then(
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
        case 'kabkota':
          return (item.kabkota ?? '').toString().trim();
        case 'pddk_mskn_n1':
          return (item.pddk_mskn_n1 ?? '0').toString().trim();
        case 'p0_n1':
          return (item.p0_n1 ?? '0').toString().trim();
        case 'gk_n1':
          return (item.gk_n1 ?? '0').toString().trim();
        case 'p1_n1':
          return (item.p1_n1 ?? '0').toString().trim();
        case 'p2_n1':
          return (item.p2_n1 ?? '0').toString().trim();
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
      if (years.isNotEmpty) return years.first;

      final rawCreated = _readField(item, 'created_at');
      final createdMatch = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(rawCreated);
      if (createdMatch != null) return createdMatch.group(0)!;
    }
    return '';
  }

  List<_KemiskinanKabkotRow> _mapRows(
    List<dynamic> rawList,
    String fallbackYear,
  ) {
    final List<_KemiskinanKabkotRow> rows = [];
    final int kabkotCount = rawList.length >= 35 ? 35 : rawList.length;

    for (int i = 0; i < kabkotCount; i++) {
      final item = rawList[i];
      final itemYear = _readField(item, 'tahun');
      rows.add(
        _KemiskinanKabkotRow(
          kabkota: _readField(item, 'kabkota'),
          pmk: _parseValue(_readField(item, 'pddk_mskn_n1')),
          p0: _parseValue(_readField(item, 'p0_n1')),
          gk: _parseValue(_readField(item, 'gk_n1')),
          p1: _parseValue(_readField(item, 'p1_n1')),
          p2: _parseValue(_readField(item, 'p2_n1')),
          tahun: itemYear.isNotEmpty ? itemYear : fallbackYear,
        ),
      );
    }

    if (rawList.length >= 36) {
      final total = rawList[35];
      final totalYear = _readField(total, 'tahun');
      rows.add(
        _KemiskinanKabkotRow(
          kabkota: _readField(total, 'kabkota'),
          pmk: _parseValue(_readField(total, 'pddk_mskn_n1')),
          p0: _parseValue(_readField(total, 'p0_n1')),
          gk: _parseValue(_readField(total, 'gk_n1')),
          p1: _parseValue(_readField(total, 'p1_n1')),
          p2: _parseValue(_readField(total, 'p2_n1')),
          tahun: totalYear.isNotEmpty ? totalYear : fallbackYear,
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
          final decimals = i == 3 ? 3 : 2; // gk is column D (index 3)
          cols[i] = cols[i].replaceAllMapped(numPattern, (m) {
            final parsed = double.tryParse(m.group(0)!);
            return parsed == null
                ? m.group(0)!
                : parsed.toStringAsFixed(decimals);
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
    final gkColRegex = RegExp(r'\br="D\d+"');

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

          final decimals = gkColRegex.hasMatch(attrs) ? 3 : 2;
          final updatedInner = inner.replaceAllMapped(vTagRegex, (vMatch) {
            final raw = vMatch.group(2)!.trim();
            if (!numberRegex.hasMatch(raw)) return vMatch.group(0)!;
            final parsed = double.tryParse(raw);
            if (parsed == null) return vMatch.group(0)!;
            return '${vMatch.group(1)}${parsed.toStringAsFixed(decimals)}${vMatch.group(3)}';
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

  Widget _centeredHeader(String title) {
    return Center(
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13.0,
          color: Colors.white,
        ),
      ),
    );
  }

  AdaptiveTableColumn<_KemiskinanKabkotRow> _numCol(
    String id,
    String title,
    double width,
    int decimals,
    double Function(_KemiskinanKabkotRow) getter,
  ) {
    return AdaptiveTableColumn<_KemiskinanKabkotRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _centeredHeader(title),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, decimals),
      cellBuilder: (_, row) {
        final isBold = row.isSummary;
        return Align(
          alignment: Alignment.centerRight,
          child: Text(
            Format.convertTo(getter(row), decimals),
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
              ? 'kemiskinan_kabkot_$year'
              : 'kemiskinan_kabkot';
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
                              child: AdaptiveTableLayout<_KemiskinanKabkotRow>(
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
                                  AdaptiveTableColumn<_KemiskinanKabkotRow>(
                                    id: 'kabkota',
                                    title: 'Kabupaten/Kota',
                                    width: tableWidth * 0.40,
                                    pin: ColumnPin.start,
                                    alignment: TableColumnAlignment.center,
                                    headerBuilder: (_) =>
                                        _centeredHeader('Kabupaten/\nKota'),
                                    cellBuilder: (_, row) {
                                      return Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          row.kabkota,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: row.isSummary
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: 12.5,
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
                                    'pmk',
                                    'Pddk\n''Miskin',
                                    tableWidth * 0.26,
                                    2,
                                    (r) => r.pmk,
                                  ),
                                  _numCol(
                                    'p0',
                                    'P0',
                                    tableWidth * 0.20,
                                    2,
                                    (r) => r.p0,
                                  ),
                                  _numCol(
                                    'gk',
                                    'GK',
                                    tableWidth * 0.24,
                                    3,
                                    (r) => r.gk,
                                  ),
                                  _numCol(
                                    'p1',
                                    'P1',
                                    tableWidth * 0.20,
                                    2,
                                    (r) => r.p1,
                                  ),
                                  _numCol(
                                    'p2',
                                    'P2',
                                    tableWidth * 0.20,
                                    2,
                                    (r) => r.p2,
                                  ),
                                ],
                                valueProviders: {
                                  'kabkota': (r) => r.kabkota,
                                  'pmk': (r) => r.pmk,
                                  'p0': (r) => r.p0,
                                  'gk': (r) => r.gk,
                                  'p1': (r) => r.p1,
                                  'p2': (r) => r.p2,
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
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: const Text(
                    'Keterangan :',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                  child: const Text(
                    'Penduduk Miskin dalam satuan ribuan jiwa.',
                    style: TextStyle(fontSize: 10.5),
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                  child: const Text(
                    'GK (Garis Kemiskinan) dalam satuan ribuan rupiah.',
                    style: TextStyle(fontSize: 10.5),
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                  child: const Text(
                    'P0 : Persentase penduduk yang berada di bawah Garis Kemiskinan.',
                    style: TextStyle(fontSize: 10.5),
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                  child: const Text(
                    'P1 : Indeks Kedalaman Kemiskinan.',
                    style: TextStyle(fontSize: 10.5),
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  child: const Text(
                    'P2 : Indeks Keparahan Kemiskinan.',
                    style: TextStyle(fontSize: 10.5),
                  ),
                ),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                  child: const Text(
                    'Sumber Data : Survei Sosial Ekonomi Nasional (SUSENAS)',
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
    );
  }
}