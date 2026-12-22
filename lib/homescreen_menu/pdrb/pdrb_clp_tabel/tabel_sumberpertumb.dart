// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_dist_pdrb_adhk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _DistPdrbAdhkRow {
  final String kode;
  final String lapanganUsaha;
  final List<double> values;
  final bool isSummary;

  const _DistPdrbAdhkRow({
    required this.kode,
    required this.lapanganUsaha,
    required this.values,
    this.isSummary = false,
  });
}

class TabelDistPdrbAdhkMigas extends StatefulWidget {
  const TabelDistPdrbAdhkMigas({super.key});

  @override
  State<TabelDistPdrbAdhkMigas> createState() => _TabelDistPdrbAdhkMigasState();
}

class _TabelDistPdrbAdhkMigasState extends State<TabelDistPdrbAdhkMigas> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryDistPdrbAdhk repositoryDistPdrbAdhk =
      RepositoryDistPdrbAdhk();
  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryDistPdrbAdhk.getData().then(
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
        case 'created_at':
          return (item.created_at ?? '').toString().trim();
        case 'a':
          return (item.a ?? '0').toString().trim();
        case 'b':
          return (item.b ?? '0').toString().trim();
        case 'c':
          return (item.c ?? '0').toString().trim();
        case 'd':
          return (item.d ?? '0').toString().trim();
        case 'e':
          return (item.e ?? '0').toString().trim();
        case 'f':
          return (item.f ?? '0').toString().trim();
        case 'g':
          return (item.g ?? '0').toString().trim();
        case 'h':
          return (item.h ?? '0').toString().trim();
        case 'i':
          return (item.i ?? '0').toString().trim();
        case 'j':
          return (item.j ?? '0').toString().trim();
        case 'k':
          return (item.k ?? '0').toString().trim();
        case 'l':
          return (item.l ?? '0').toString().trim();
        case 'm_n':
          return (item.m_n ?? '0').toString().trim();
        case 'o':
          return (item.o ?? '0').toString().trim();
        case 'p':
          return (item.p ?? '0').toString().trim();
        case 'q':
          return (item.q ?? '0').toString().trim();
        case 'r_s_t_u':
          return (item.r_s_t_u ?? '0').toString().trim();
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

  String _parseYearToken(String rawCreatedAt, String fallback) {
    final match = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(rawCreatedAt);
    if (match != null) return match.group(0)!;
    if (rawCreatedAt.length >= 4) return rawCreatedAt.substring(0, 4);
    return rawCreatedAt.isNotEmpty ? rawCreatedAt : fallback;
  }

  List<String> _extractYears(List<dynamic> items) {
    // Explicit row-to-year mapping:
    // thn1 <- row 5 (index 4), thn2 <- row 4 (index 3), thn3 <- row 3 (index 2),
    // thn4 <- row 2 (index 1), thn5 <- row 1 (index 0)
    final thn1 = items.length > 4
        ? _parseYearToken(_readField(items[4], 'created_at'), 'Thn 1')
        : 'Thn 1';
    final thn2 = items.length > 3
        ? _parseYearToken(_readField(items[3], 'created_at'), 'Thn 2')
        : 'Thn 2';
    final thn3 = items.length > 2
        ? _parseYearToken(_readField(items[2], 'created_at'), 'Thn 3')
        : 'Thn 3';
    final thn4 = items.length > 1
        ? _parseYearToken(_readField(items[1], 'created_at'), 'Thn 4')
        : 'Thn 4';
    final thn5 = items.isNotEmpty
        ? _parseYearToken(_readField(items[0], 'created_at'), 'Thn 5')
        : 'Thn 5';
    return [thn1, thn2, thn3, thn4, thn5];
  }

  String _sanitizeFileToken(String value) {
    return value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').trim();
  }

  String _buildExportFileName(List<String> years) {
    final thn1 = _sanitizeFileToken(years.isNotEmpty ? years.first : '');
    final thn5 = _sanitizeFileToken(years.length > 4 ? years.last : '');
    if (thn1.isNotEmpty && thn5.isNotEmpty) {
      return 'sumber_pertumbuhan_pdrb_adhk_${thn1}_$thn5';
    }
    if (thn1.isNotEmpty) {
      return 'sumber_pertumbuhan_pdrb_adhk_$thn1';
    }
    if (thn5.isNotEmpty) {
      return 'sumber_pertumbuhan_pdrb_adhk_$thn5';
    }
    return 'sumber_pertumbuhan_pdrb_adhk_';
  }

  List<_DistPdrbAdhkRow> _buildRows(List<dynamic> items) {
    final orderedItems = [
      items[4], // thn1
      items[3], // thn2
      items[2], // thn3
      items[1], // thn4
      items[0], // thn5
    ];

    const specs = [
      ('A', 'Pertanian, Kehutanan, dan Perikanan', 'a'),
      ('B', 'Pertambangan dan Penggalian', 'b'),
      ('C', 'Industri Pengolahan', 'c'),
      ('D', 'Pengadaan Listrik dan Gas', 'd'),
      ('E', 'Pengadaan Air, Pengelolaan Sampah, Limbah dan Daur Ulang', 'e'),
      ('F', 'Konstruksi', 'f'),
      (
        'G',
        'Perdagangan Besar dan Eceran; Reparasi Mobil dan Sepeda Motor',
        'g',
      ),
      ('H', 'Transportasi dan Pergudangan', 'h'),
      ('I', 'Penyediaan Akomodasi dan Makan Minum', 'i'),
      ('J', 'Informasi dan Komunikasi', 'j'),
      ('K', 'Jasa Keuangan dan Asuransi', 'k'),
      ('L', 'Real Estat', 'l'),
      ('M_N', 'Jasa Perusahaan', 'm_n'),
      (
        'O',
        'Administrasi Pemerintahan, Pertahanan dan Jaminan Sosial Wajib',
        'o',
      ),
      ('P', 'Jasa Pendidikan', 'p'),
      ('Q', 'Jasa Kesehatan dan Kegiatan Sosial', 'q'),
      ('R_S_T_U', 'Jasa Lainnya', 'r_s_t_u'),
    ];

    final rows = specs.map((spec) {
      final (kode, nama, field) = spec;
      return _DistPdrbAdhkRow(
        kode: kode,
        lapanganUsaha: '$kode - $nama',
        values: orderedItems
            .map((item) => _parseDouble(_readField(item, field)))
            .toList(),
      );
    }).toList();

    rows.add(
      _DistPdrbAdhkRow(
        kode: 'TOTAL',
        lapanganUsaha: 'Total PDRB',
        values: orderedItems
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
      height: 40,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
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
          if (isipdrb.length < 5) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final years = _extractYears(isipdrb);
          final String exportFileName = _buildExportFileName(years);
          final rows = _buildRows(isipdrb);

          final th4 = years[3];
          final th5 = years[4];

          final columns = <AdaptiveTableColumn<_DistPdrbAdhkRow>>[
            AdaptiveTableColumn<_DistPdrbAdhkRow>(
              id: 'lapangan_usaha',
              title: 'Lapangan Usaha',
              width: screenWidth * 0.42,
              pin: ColumnPin.start,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Lapangan\nUsaha'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  row.isSummary ? row.lapanganUsaha : row.kode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: row.isSummary ? 13 : 12.5,
                    color: const Color.fromARGB(255, 17, 17, 17),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < years.length; i++)
              AdaptiveTableColumn<_DistPdrbAdhkRow>(
                id: 'tahun_${years[i]}_$i',
                title: years[i],
                width: screenWidth * 0.25,
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(years[i]),
                valueFormatter: (v) =>
                    Format.convertTo((v as double?) ?? 0.0, 2),
                cellBuilder: (_, row) => Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    Format.convertTo(row.values[i], 2),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: row.isSummary
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: row.isSummary ? 12.5 : 12,
                      color: const Color.fromARGB(255, 17, 17, 17),
                    ),
                  ),
                ),
              ),
          ];

          final valueProviders = <String, Object? Function(_DistPdrbAdhkRow)>{
            'lapangan_usaha': (r) => r.lapanganUsaha,
            for (int i = 0; i < years.length; i++)
              'tahun_${years[i]}_$i': (r) => r.values[i],
          };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PopupMenuTheme(
                  data: const PopupMenuThemeData(menuPadding: EdgeInsets.zero),
                  child: AdaptiveTableLayout<_DistPdrbAdhkRow>(
                    key: ValueKey('dist_pdrb_adhk_migas_${years.join("_")}'),
                    items: rows,
                    rowKey: (row) => row.kode,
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
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
                child: Text(
                  'Tahun $th4 merupakan angka sementara\n'
                  'Tahun $th5 merupakan angka sangat sementara',
                  style: const TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.normal,
                  ),
                  textAlign: TextAlign.left,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
