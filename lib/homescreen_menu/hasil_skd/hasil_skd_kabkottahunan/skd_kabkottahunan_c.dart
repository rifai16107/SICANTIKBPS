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

void main() => runApp(const MaterialApp(home: SkdkabkotTahunanC()));

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/skd-hasil-tahunan');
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
  final String ikk_n1;
  final String ipak_n1;
  final String ikk_n2;
  final String ipak_n2;
  final String ikk_n3;
  final String ipak_n3;
  final String ikk_n4;
  final String ipak_n4;
  final String created_at;
  final String updated_at;
  final String tahun;

  Data({
    required this.id,
    required this.wilayah,
    required this.ikk_n1,
    required this.ipak_n1,
    required this.ikk_n2,
    required this.ipak_n2,
    required this.ikk_n3,
    required this.ipak_n3,
    required this.ikk_n4,
    required this.ipak_n4,
    required this.tahun,
    required this.created_at,
    required this.updated_at,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      wilayah: json['wilayah']?.toString() ?? '',
      ikk_n1: json['ikk_n1']?.toString() ?? '',
      ipak_n1: json['ipak_n1']?.toString() ?? '',
      ikk_n2: json['ikk_n2']?.toString() ?? '',
      ipak_n2: json['ipak_n2']?.toString() ?? '',
      ikk_n3: json['ikk_n3']?.toString() ?? '',
      ipak_n3: json['ipak_n3']?.toString() ?? '',
      ikk_n4: json['ikk_n4']?.toString() ?? '',
      ipak_n4: json['ipak_n4']?.toString() ?? '',
      tahun: json['tahun']?.toString() ?? '',
      created_at: json['created_at']?.toString() ?? '',
      updated_at: json['updated_at']?.toString() ?? '',
    );
  }
}

class _SkdKabkotRow {
  final String kabkota;
  final String ikk;
  final String ipak;
  final bool isSummary;

  const _SkdKabkotRow({
    required this.kabkota,
    required this.ikk,
    required this.ipak,
    this.isSummary = false,
  });
}

class SkdkabkotTahunanC extends StatefulWidget {
  const SkdkabkotTahunanC({super.key});

  @override
  State<SkdkabkotTahunanC> createState() => _SkdkabkotTahunanCState();
}

class _SkdkabkotTahunanCState extends State<SkdkabkotTahunanC> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  static const List<String> _wilayahCodes = [
    '01', '02', '03', '04', '05', '06', '07', '08', '09', '10',
    '11', '12', '13', '14', '15', '16', '17', '18', '19', '20',
    '21', '22', '23', '24', '25', '26', '27', '28', '29', '71',
    '72', '73', '74', '75', '76',
  ];

  late final Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  String _extractYear(List<Data> rawList) {
    if (rawList.isEmpty) return '';
    final rawTahun = rawList.first.tahun.trim();
    if (rawTahun.length >= 14) {
      return rawTahun.substring(10, 14);
    }
    return rawTahun;
  }

  String _formatWilayahWithCode(String wilayah, int index) {
    final clean = wilayah.trim();
    if (clean.isEmpty) return '';

    if (RegExp(r'^\d{2}\.\s*').hasMatch(clean)) {
      return clean;
    }

    if (index < _wilayahCodes.length) {
      return '${_wilayahCodes[index]}. $clean';
    }
    return clean;
  }

  List<_SkdKabkotRow> _mapRows(List<Data> rawList) {
    return List.generate(rawList.length, (i) {
      final data = rawList[i];
      final label = _formatWilayahWithCode(data.wilayah, i);
      final isSummary =
          i == 35 || data.wilayah.toLowerCase().contains('jawa tengah');
      return _SkdKabkotRow(
        kabkota: label,
        ikk: data.ikk_n3,
        ipak: data.ipak_n3,
        isSummary: isSummary,
      );
    });
  }

  double _parseMetric(String raw) {
    final cleaned =
        raw.replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.-]'), '').trim();
    return double.tryParse(cleaned) ?? 0.0;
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
      final lines = rawText.split('\n');
      final cleanedLines = lines.map((line) {
        if (line.trim().isEmpty) return line;
        final sep = line.contains(';') && !line.contains(',') ? ';' : ',';
        final cols = line.split(sep);
        if (cols.length >= 3 && !cols[1].toLowerCase().contains('ikk')) {
          cols[1] = _parseMetric(cols[1]).toStringAsFixed(2);
          cols[2] = _parseMetric(cols[2]).toStringAsFixed(2);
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

    final sharedStrings = <String>[];
    final sstFile = archive.findFile('xl/sharedStrings.xml');
    if (sstFile != null) {
      final sstXml =
          utf8.decode(sstFile.content as List<int>, allowMalformed: true);
      for (final m in RegExp(r'<si[^>]*>([\s\S]*?)</si>').allMatches(sstXml)) {
        final text = RegExp(r'<t[^>]*>([^<]*)</t>')
            .allMatches(m.group(1)!)
            .map((t) => t.group(1)!)
            .join();
        sharedStrings.add(text);
      }
    }

    final cellTagRegex = RegExp(r'<c\b([^>]*)>([\s\S]*?)</c>');
    final metricColRegex = RegExp(r'\br="[BC]\d+"');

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
          (m) =>
              'formatCode="${m.group(1)!.replaceAll(RegExp(r'0\.0+'), '0.00')}"',
        );
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }

      if (path.startsWith('xl/worksheets/sheet') && path.endsWith('.xml')) {
        var xml = utf8.decode(data, allowMalformed: true);
        xml = xml.replaceAllMapped(cellTagRegex, (match) {
          var attrs = match.group(1)!;
          final inner = match.group(2)!;

          if (!metricColRegex.hasMatch(attrs) ||
              RegExp(r'\br="[BC]1"').hasMatch(attrs)) {
            return match.group(0)!;
          }

          String? rawText;
          if (attrs.contains('t="s"')) {
            final idxMatch = RegExp(r'<v[^>]*>(\d+)</v>').firstMatch(inner);
            final idx =
                idxMatch != null ? int.tryParse(idxMatch.group(1)!) : null;
            if (idx != null && idx >= 0 && idx < sharedStrings.length) {
              rawText = sharedStrings[idx];
            }
          } else if (attrs.contains('t="inlineStr"')) {
            final tMatch = RegExp(r'<t[^>]*>([^<]*)</t>').firstMatch(inner);
            rawText = tMatch?.group(1);
          } else {
            final vMatch = RegExp(r'<v[^>]*>([^<]*)</v>').firstMatch(inner);
            rawText = vMatch?.group(1);
          }

          if (rawText == null) return match.group(0)!;
          final parsed = double.tryParse(rawText.replaceAll(',', '.').trim());
          if (parsed == null) return match.group(0)!;

          attrs = attrs.replaceAll(RegExp(r'\s*t="[^"]*"'), '');
          return '<c$attrs><v>${parsed.toStringAsFixed(2)}</v></c>';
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
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13.0,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: FutureBuilder<List<Data>>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final rawList = snapshot.data ?? const <Data>[];
          if (rawList.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _extractYear(rawList);
          final rows = _mapRows(rawList);
          final String exportFileName = year.isNotEmpty
              ? 'skd_tahunan_kabkot_$year'
              : 'skd_tahunan_kabkot';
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
                              child: AdaptiveTableLayout<_SkdKabkotRow>(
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
                                  onExport:
                                      (format, bytes, exportedFileName) async {
                                        final normalizedBytes =
                                            _normalizeExportBytes(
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
                                    fontSize: 13.0,
                                    color: Colors.white,
                                  ),
                                  rowBackgroundColor: const Color(0xFFF5FAFF),
                                  alternateRowBackgroundColor: const Color(
                                    0xFFE3F2FD,
                                  ),
                                  useAlternateRows: true,
                                ),
                                columns: [
                                  AdaptiveTableColumn<_SkdKabkotRow>(
                                    id: 'kabkota',
                                    title: 'Kabupaten/Kota',
                                    width: tableWidth * 0.45,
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
                                  AdaptiveTableColumn<_SkdKabkotRow>(
                                    id: 'ikk',
                                    title: 'Indeks Kepuasan Konsumen (IKK)',
                                    width: tableWidth * 0.42,
                                    alignment: TableColumnAlignment.center,
                                    headerBuilder: (_) => _centeredHeader(
                                      'IKK\n(Indeks Kepuasan\nKonsumen)',
                                    ),
                                    cellBuilder: (_, row) => Center(
                                      child: Text(
                                        row.ikk,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: const Color.fromARGB(
                                            255,
                                            17,
                                            17,
                                            17,
                                          ),
                                          fontWeight: row.isSummary
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                  AdaptiveTableColumn<_SkdKabkotRow>(
                                    id: 'ipak',
                                    title: 'Indeks Persepsi Anti Korupsi (IPAK)',
                                    width: tableWidth * 0.45,
                                    alignment: TableColumnAlignment.center,
                                    headerBuilder: (_) => _centeredHeader(
                                      'IPAK\n(Indeks Persepsi\nAnti Korupsi)',
                                    ),
                                    cellBuilder: (_, row) => Center(
                                      child: Text(
                                        row.ipak,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: const Color.fromARGB(
                                            255,
                                            17,
                                            17,
                                            17,
                                          ),
                                          fontWeight: row.isSummary
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                valueProviders: {
                                  'kabkota': (r) => r.kabkota,
                                  'ikk': (r) => r.ikk,
                                  'ipak': (r) => r.ipak,
                                },
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: CatatanWidget(),
                ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(1),
          alignment: Alignment.centerLeft,
          child: RichText(
            textAlign: TextAlign.left,
            text: const TextSpan(
              text: 'Sumber:',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              children: <TextSpan>[
                TextSpan(
                  text: ' Survei Kebutuhan Data (SKD)',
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
        ),
        Container(
          padding: const EdgeInsets.all(3),
          alignment: Alignment.centerLeft,
          child: const Text(
            'Keterangan:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(3),
          alignment: Alignment.centerLeft,
          child: RichText(
            textAlign: TextAlign.left,
            text: const TextSpan(
              text: 'IKK:',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              children: <TextSpan>[
                TextSpan(
                  text:
                      ' Indeks Kepuasaan Konsumen (IKK), diperoleh dari SKD tahunan yang dilakukan terhadap pengguna layanan PST (pelayanan Statistik Terpadu)',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'Roboto',
                    color: Colors.black,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(3),
          alignment: Alignment.centerLeft,
          child: RichText(
            textAlign: TextAlign.left,
            text: const TextSpan(
              text: 'IPAK:',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              children: <TextSpan>[
                TextSpan(
                  text:
                      ' Indeks Persepsi Anti Korupsi, diperoleh dari SKD tahunan yang dilakukan terhadap pengguna layanan PST (pelayanan Statistik Terpadu)',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'Roboto',
                    color: Colors.black,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}