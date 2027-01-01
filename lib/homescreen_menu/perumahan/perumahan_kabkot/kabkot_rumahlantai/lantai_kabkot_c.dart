// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const MaterialApp(home: RumahkabkotLantaiC()));

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/rumahkabkot-lantai');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    var cokk = jsonDecode(response.body);
    return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
  } else {
    throw Exception('Unexpected error occured!');
  }
}

class Data {
  final int id;
  final String wilayah;
  final String marmer_granit_n3;
  final String keramik_n3;
  final String parket_vinil_n3;
  final String kayu_papan_n3;
  final String semen_bata_n3;
  final String bambu_n3;
  final String tanah_n3;
  final String lainnya_n3;
  final String total_n3;
  final String tahun;

  Data({
    required this.id,
    required this.wilayah,
    required this.marmer_granit_n3,
    required this.keramik_n3,
    required this.parket_vinil_n3,
    required this.kayu_papan_n3,
    required this.semen_bata_n3,
    required this.bambu_n3,
    required this.tanah_n3,
    required this.lainnya_n3,
    required this.total_n3,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      wilayah: (json['wilayah'] ?? '').toString(),
      marmer_granit_n3: (json['marmer_granit_n3'] ?? '').toString(),
      keramik_n3: (json['keramik_n3'] ?? '').toString(),
      parket_vinil_n3: (json['parket_vinil_n3'] ?? '').toString(),
      kayu_papan_n3: (json['kayu_papan_n3'] ?? '').toString(),
      semen_bata_n3: (json['semen_bata_n3'] ?? '').toString(),
      bambu_n3: (json['bambu_n3'] ?? '').toString(),
      tanah_n3: (json['tanah_n3'] ?? '').toString(),
      lainnya_n3: (json['lainnya_n3'] ?? '').toString(),
      total_n3: (json['total_n3'] ?? '').toString(),
      tahun: (json['tahun'] ?? '').toString(),
    );
  }
}

class _LantaiRow {
  final String id;
  final String wilayah;
  final List<String> values;
  final bool isSummary;

  const _LantaiRow({
    required this.id,
    required this.wilayah,
    required this.values,
    this.isSummary = false,
  });
}

class RumahkabkotLantaiC extends StatefulWidget {
  const RumahkabkotLantaiC({super.key});

  @override
  State<RumahkabkotLantaiC> createState() => _RumahkabkotLantaiCState();
}

class _RumahkabkotLantaiCState extends State<RumahkabkotLantaiC> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  static const List<String> _fixedWilayah = [
    '01. Cilacap',
    '02. Banyumas',
    '03. Purbalingga',
    '04. Banjarnegara',
    '05. Kebumen',
    '06. Purworejo',
    '07. Wonosobo',
    '08. Magelang',
    '09. Boyolali',
    '10. Klaten',
    '11. Sukoharjo',
    '12. Wonogiri',
    '13. Karanganyar',
    '14. Sragen',
    '15. Grobogan',
    '16. Blora',
    '17. Rembang',
    '18. Pati',
    '19. Kudus',
    '20. Jepara',
    '21. Demak',
    '22. Semarang',
    '23. Temanggung',
    '24. Kendal',
    '25. Batang',
    '26. Pekalongan',
    '27. Pemalang',
    '28. Tegal',
    '29. Brebes',
    '71. Kota Magelang',
    '72. Kota Surakarta',
    '73. Kota Salatiga',
    '74. Kota Semarang',
    '75. Kota Pekalongan',
    '76. Kota Tegal',
    'Jawa Tengah',
  ];

  late final Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  String _sanitizeFileToken(String value) {
    return value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').trim();
  }

  String _extractYear(List<Data> items) {
    if (items.isEmpty) return '';
    // Remark: Year is taken from items.first.tahun (API JSON field 'tahun') using substring(0, 4)
    final raw = items.first.tahun.trim();
    if (raw.length >= 14) {
      return _sanitizeFileToken(raw.substring(10, 14));
    }
    return _sanitizeFileToken(raw);
  }

  String _formatWilayah(int index, Data item) {
    if (index < _fixedWilayah.length) {
      return _fixedWilayah[index];
    }
    return item.wilayah.trim();
  }

  List<_LantaiRow> _buildRows(List<Data> items) {
    return List.generate(items.length, (i) {
      final item = items[i];
      final label = _formatWilayah(i, item);
      final isSummary = i == 35 || label.toLowerCase().contains('jawa tengah');
      return _LantaiRow(
        id: 'row_$i',
        wilayah: label,
        isSummary: isSummary,
        values: [
          item.marmer_granit_n3,
          item.keramik_n3,
          item.parket_vinil_n3,
          item.kayu_papan_n3,
          item.semen_bata_n3,
          item.bambu_n3,
          item.tanah_n3,
          item.lainnya_n3,
          item.total_n3,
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
    final isSingleLine = !title.contains('\n');
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Text(
        title,
        textAlign: TextAlign.center,
        softWrap: !isSingleLine,
        maxLines: isSingleLine ? 1 : 3,
        overflow: TextOverflow.visible,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 11,
          height: 1.15,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final tableHeight = screenHeight * 0.65;
    final wilayahWidth = (screenWidth * 0.42).clamp(145.0, 210.0);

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
            return Center(child: Text(snapshot.error.toString()));
          }

          final allItems = snapshot.data ?? const [];
          if (allItems.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _extractYear(allItems);
          final exportFileName = year.isNotEmpty
              ? 'rumahkabkot_lantai_$year'
              : 'rumahkabkot_lantai';
          final rows = _buildRows(allItems);

          final headers = [
            'Marmer/\nGranit',
            'Keramik',
            'Parket/Vinil/\nKarpet/Ubin/\nTegel/Teraso',
            'Kayu/\nPapan',
            'Semen/\nBata Merah',
            'Bambu',
            'Tanah',
            'Lainnya',
            'Jumlah',
          ];

          final colWidths = [
            (screenWidth * 0.28).clamp(80.0, 215.0), // Marmer/Granit
            (screenWidth * 0.22).clamp(80.0, 130.0), // Keramik
            (screenWidth * 0.34).clamp(115.0, 165.0), // Parket/Vinil/Karpet/...
            (screenWidth * 0.24).clamp(80.0, 170.0), // Kayu/Papan
            (screenWidth * 0.25).clamp(95.0, 145.0), // Semen/Bata Merah
            (screenWidth * 0.22).clamp(80.0, 130.0), // Bambu
            (screenWidth * 0.22).clamp(80.0, 130.0), // Tanah
            (screenWidth * 0.22).clamp(80.0, 130.0), // Lainnya
            (screenWidth * 0.25).clamp(88.0, 155.0), // Jumlah
          ];

          final columns = <AdaptiveTableColumn<_LantaiRow>>[
            AdaptiveTableColumn<_LantaiRow>(
              id: 'wilayah',
              title: 'Kabupaten/Kota',
              width: wilayahWidth,
              pin: ColumnPin.start,
              alignment: TableColumnAlignment.center,
              headerBuilder: (_) => _headerCell('Kabupaten/\nKota'),
              cellBuilder: (_, row) => Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                child: Text(
                  row.wilayah,
                  softWrap: false,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    fontWeight: row.isSummary
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 11.5,
                    color: const Color.fromARGB(255, 17, 17, 17),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < headers.length; i++)
              AdaptiveTableColumn<_LantaiRow>(
                id: 'col_$i',
                title: headers[i].replaceAll('\n', ' '),
                width: colWidths[i],
                alignment: TableColumnAlignment.end,
                headerBuilder: (_) => _headerCell(headers[i]),
                cellBuilder: (_, row) => Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0,
                  ),
                  child: Text(
                    row.values[i],
                    textAlign: TextAlign.right,
                    softWrap: false,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontWeight: row.isSummary
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 11,
                      color: const Color.fromARGB(255, 17, 17, 17),
                    ),
                  ),
                ),
              ),
          ];

          final valueProviders = <String, Object? Function(_LantaiRow)>{
            'wilayah': (r) => r.wilayah,
            for (int i = 0; i < headers.length; i++)
              'col_$i': (r) => r.values[i],
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: tableHeight,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(
                      menuPadding: EdgeInsets.zero,
                    ),
                    child: Theme(
                      data: Theme.of(scaffoldContext).copyWith(
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: const VisualDensity(
                          horizontal: 0,
                          vertical: -4,
                        ),
                        listTileTheme: const ListTileThemeData(
                          dense: true,
                          minVerticalPadding: 0,
                          horizontalTitleGap: 8,
                          visualDensity: VisualDensity(
                            horizontal: 0,
                            vertical: -4,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 0,
                          ),
                        ),
                        checkboxTheme: const CheckboxThemeData(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity(
                            horizontal: -4,
                            vertical: -4,
                          ),
                        ),
                        cardTheme: const CardThemeData(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                        ),
                      ),
                      child: AdaptiveTableLayout<_LantaiRow>(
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
                        theme:
                            AdaptiveTableTheme.light(
                              scaffoldContext,
                              accentColor: _bluePrimary,
                            ).copyWith(
                              cardMargin: EdgeInsets.zero,
                              headerBackgroundColor: _bluePrimary,
                              headerTextStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                color: Colors.white,
                              ),
                              rowBackgroundColor: const Color(0xFFF5FAFF),
                              alternateRowBackgroundColor: const Color(
                                0xFFE3F2FD,
                              ),
                              useAlternateRows: true,
                            ),
                        columns: columns,
                        valueProviders: valueProviders,
                      ),
                    ),
                  ),
                ),
                const CatatanWidget(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class CatatanWidget extends StatelessWidget {
  const CatatanWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 52),
      decoration: const BoxDecoration(
        color: Color(0xFFF5FAFF),
        border: Border(top: BorderSide(color: Color(0xFF90CAF9), width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RichText(
            textAlign: TextAlign.left,
            text: const TextSpan(
              text: 'Sumber:',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 11.5,
              ),
              children: <TextSpan>[
                TextSpan(
                  text: ' Survei Sosial Ekonomi Nasional (Susenas)',
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'Roboto',
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Keterangan:',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 1),
          const Text(
            'Tanda strip (-), menunjukkan bahwa data bernilai nol (0) mutlak yang berarti tidak ada data/nilai estimasi pada sel tabel tersebut.',
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontSize: 10.5,
              fontFamily: 'Roboto',
              color: Colors.black,
              fontWeight: FontWeight.normal,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'NA (Not Applicable), menunjukkan bahwa data tidak dapat ditampilkan karena nilai relative standard error (RSE) lebih dari 50 persen.',
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontSize: 10.5,
              fontFamily: 'Roboto',
              color: Colors.black,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}