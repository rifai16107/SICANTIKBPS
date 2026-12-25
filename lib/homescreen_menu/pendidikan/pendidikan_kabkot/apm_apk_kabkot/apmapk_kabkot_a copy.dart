// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class RepositoryPendidikanKabkotApmapk {
  final _baseURL = 'https://bps-3301-asap.my.id/api/pendidikankabkot-apmapk';

  Future<List<ModelPendidikanKabkotApmapk>> getData() async {
    final response = await http.get(Uri.parse(_baseURL));

    if (response.statusCode == 200) {
      var cokk = jsonDecode(response.body);
      return (cokk['data'] as List)
          .map(
            (isipendidikan) =>
                ModelPendidikanKabkotApmapk.fromJson(isipendidikan),
          )
          .toList();
    } else {
      throw Exception('Unexpected error occurred!');
    }
  }
}

class ModelPendidikanKabkotApmapk {
  final int id;
  final String wilayah;
  final String apmsd_n1;
  final String apmsmp_n1;
  final String apmsma_n1;
  final String apksd_n1;
  final String apksmp_n1;
  final String apksma_n1;
  final String tahun;

  ModelPendidikanKabkotApmapk({
    required this.id,
    required this.wilayah,
    required this.apmsd_n1,
    required this.apmsmp_n1,
    required this.apmsma_n1,
    required this.apksd_n1,
    required this.apksmp_n1,
    required this.apksma_n1,
    required this.tahun,
  });

  factory ModelPendidikanKabkotApmapk.fromJson(Map<String, dynamic> json) {
    return ModelPendidikanKabkotApmapk(
      id: json['id'],
      wilayah: json['wilayah'],
      apmsd_n1: json['apmsd_n1'],
      apmsmp_n1: json['apmsmp_n1'],
      apmsma_n1: json['apmsma_n1'],
      apksd_n1: json['apksd_n1'],
      apksmp_n1: json['apksmp_n1'],
      apksma_n1: json['apksma_n1'],
      tahun: json['tahun'],
    );
  }
}

class PendidikanKabkotApmapkA extends StatefulWidget {
  const PendidikanKabkotApmapkA({Key? key}) : super(key: key);

  @override
  State<PendidikanKabkotApmapkA> createState() =>
      _PendidikanKabkotApmapkAState();
}

class _PendidikanKabkotApmapkAState extends State<PendidikanKabkotApmapkA> {
  final RepositoryPendidikanKabkotApmapk _repository =
      RepositoryPendidikanKabkotApmapk();
  late final Future<List<ModelPendidikanKabkotApmapk>> _futureData =
      _repository.getData();

  final ScrollController _headerHScroll = ScrollController();
  final ScrollController _bodyHScroll = ScrollController();
  bool _syncingFromHeader = false;
  bool _syncingFromBody = false;

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _rowLight = Color(0xFFF5FAFF);
  static const Color _rowAlt = Color(0xFFE3F2FD);
  static const Color _gridBorder = Color(0xFFBBDEFB);
  static const Color _headerDivider = Color(0xFF42A5F5);

  static const double _firstColWidth = 140.0;
  static const double _numColWidth = 85.0;
  static const double _groupWidth = _numColWidth * 3; // 255.0
  static const double _headerHeight = 56.0;
  static const double _groupRowHeight = 26.0;
  static const double _rowHeight = 30.0;

  @override
  void initState() {
    super.initState();
    _headerHScroll.addListener(() {
      if (_syncingFromBody) return;
      _syncingFromHeader = true;
      if (_bodyHScroll.hasClients) {
        _bodyHScroll.jumpTo(_headerHScroll.offset);
      }
      _syncingFromHeader = false;
    });

    _bodyHScroll.addListener(() {
      if (_syncingFromHeader) return;
      _syncingFromBody = true;
      if (_headerHScroll.hasClients) {
        _headerHScroll.jumpTo(_bodyHScroll.offset);
      }
      _syncingFromBody = false;
    });
  }

  @override
  void dispose() {
    _headerHScroll.dispose();
    _bodyHScroll.dispose();
    super.dispose();
  }

  double _num(String? v) {
    if (v == null) return 0.0;
    return double.tryParse(v.replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => Format.convertTo(v ?? 0.0, 2);

  String _extractYear(List<ModelPendidikanKabkotApmapk> items) {
    if (items.isEmpty) return '';
    final raw = items.first.tahun.trim();
    if (raw.length >= 4) return raw.substring(0, 4);
    return raw;
  }

  Uint8List _buildCsvBytes(List<ModelPendidikanKabkotApmapk> items) {
    final buffer = StringBuffer();
    buffer.writeln('Kabupaten/Kota,APM SD,APM SMP,APM SMA,APK SD,APK SMP,APK SMA');
    for (final row in items) {
      final escapedWilayah = '"${row.wilayah.replaceAll('"', '""')}"';
      buffer.writeln(
        [
          escapedWilayah,
          _num(row.apmsd_n1).toStringAsFixed(2),
          _num(row.apmsmp_n1).toStringAsFixed(2),
          _num(row.apmsma_n1).toStringAsFixed(2),
          _num(row.apksd_n1).toStringAsFixed(2),
          _num(row.apksmp_n1).toStringAsFixed(2),
          _num(row.apksma_n1).toStringAsFixed(2),
        ].join(','),
      );
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  Uint8List _forceTwoDecimalsInXlsx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    final output = Archive();

    final cellTagRegex = RegExp(r'<c\b([^>]*)>([\s\S]*?)</c>');
    final vTagRegex = RegExp(r'(<v[^>]*>)([^<]+)(</v>)');
    final numberRegex = RegExp(r'^-?\d+(?:\.\d+)?$');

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
          final original = m.group(1)!;
          if (original.contains('0.0')) {
            return 'formatCode="0.00"';
          }
          return m.group(0)!;
        });
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }

      if (path.startsWith('xl/worksheets/sheet') && path.endsWith('.xml')) {
        var xml = utf8.decode(data, allowMalformed: true);
        xml = xml.replaceAllMapped(cellTagRegex, (match) {
          final attrs = match.group(1)!;
          final inner = match.group(2)!;
          if (attrs.contains('t="s"') ||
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

  Uint8List _normalizeExportBytes(
    String format,
    Uint8List bytes,
    String exportedFileName,
  ) {
    final name = exportedFileName.toLowerCase();
    final fmtStr = format.toLowerCase();

    if (name.endsWith('.csv') || fmtStr.contains('csv')) {
      final rawText = utf8.decode(bytes, allowMalformed: true);
      final numPattern = RegExp(r'(?<![A-Za-z0-9_])-?\d+\.\d+');
      final cleaned = rawText.replaceAllMapped(numPattern, (m) {
        final parsed = double.tryParse(m.group(0)!);
        return parsed == null ? m.group(0)! : parsed.toStringAsFixed(2);
      });
      return Uint8List.fromList(utf8.encode(cleaned));
    }

    if (name.endsWith('.xlsx') || fmtStr.contains('xlsx')) {
      try {
        return _forceTwoDecimalsInXlsx(bytes);
      } catch (_) {
        return bytes;
      }
    }

    return bytes;
  }

  Future<void> _showExportFormatSheet(
    BuildContext context,
    List<ModelPendidikanKabkotApmapk> items,
    String baseFileName,
  ) async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Text(
                'Pilih Format Ekspor ($baseFileName)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.table_chart, color: _bluePrimary),
                title: const Text('Export CSV (.csv)'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final fileName = '$baseFileName.csv';
                  final bytes = _normalizeExportBytes(
                    'csv',
                    _buildCsvBytes(items),
                    fileName,
                  );
                  await _showExportDestinationSheet(context, bytes, fileName);
                },
              ),
            ],
          ),
        );
      },
    );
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

  Widget _buildGroupHeaderBlock({
    required String groupTitle,
    required List<String> subTitles,
  }) {
    return SizedBox(
      width: _groupWidth,
      height: _headerHeight,
      child: Column(
        children: [
          // Top merged group header: NO vertical lines inside APM or APK
          Container(
            width: _groupWidth,
            height: _groupRowHeight,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: _bluePrimary,
              border: Border(
                left: BorderSide(color: _headerDivider, width: 1.0),
                bottom: BorderSide(color: _headerDivider, width: 1.0),
              ),
            ),
            child: Text(
              groupTitle,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                letterSpacing: 0.6,
              ),
            ),
          ),
          // Bottom sub-columns: vertical dividers only between SD / SMP / SMA
          Expanded(
            child: Row(
              children: List.generate(subTitles.length, (i) {
                return Container(
                  width: _numColWidth,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _bluePrimary,
                    border: Border(
                      left: BorderSide(
                        color: i == 0 ? _headerDivider : Colors.white30,
                        width: i == 0 ? 1.0 : 0.8,
                      ),
                    ),
                  ),
                  child: Text(
                    subTitles[i],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValueCell(String text, {bool isBold = false}) {
    return Container(
      width: _numColWidth,
      height: _rowHeight,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(color: _gridBorder, width: 0.7),
          bottom: BorderSide(color: _gridBorder, width: 0.7),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: const Color(0xFF111111),
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: FutureBuilder<List<ModelPendidikanKabkotApmapk>>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Database Error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _extractYear(items);
          final baseFileName = year.isNotEmpty
              ? 'pendidikan_kabkot_apmapk_$year'
              : 'pendidikan_kabkot_apmapk';

          final double tableHeight = (screenHeight * 0.68).clamp(380.0, 580.0);

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // Export action bar (matches top-right export icon feel)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Ekspor CSV',
                        icon: const Icon(
                          Icons.file_download_outlined,
                          color: _bluePrimary,
                        ),
                        onPressed: () => _showExportFormatSheet(
                          scaffoldContext,
                          items,
                          baseFileName,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Table with Pinned First Column + Merged Group Headers
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    height: tableHeight,
                    decoration: BoxDecoration(
                      border: Border.all(color: _headerDivider, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        // HEADER ROW
                        Row(
                          children: [
                            Container(
                              width: _firstColWidth,
                              height: _headerHeight,
                              color: _bluePrimary,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: const Text(
                                'Kabupaten/\nKota',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _headerHScroll,
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _buildGroupHeaderBlock(
                                      groupTitle: 'APM',
                                      subTitles: const ['SD', 'SMP', 'SMA'],
                                    ),
                                    _buildGroupHeaderBlock(
                                      groupTitle: 'APK',
                                      subTitles: const ['SD', 'SMP', 'SMA'],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // BODY ROWS (vertical scroll + synchronized horizontal scroll)
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Pinned left column
                                SizedBox(
                                  width: _firstColWidth,
                                  child: Column(
                                    children: List.generate(items.length, (i) {
                                      final row = items[i];
                                      final isProv = row.wilayah
                                          .toLowerCase()
                                          .contains('jawa tengah');
                                      return Container(
                                        width: _firstColWidth,
                                        height: _rowHeight,
                                        alignment: Alignment.centerLeft,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: i.isEven ? _rowLight : _rowAlt,
                                          border: const Border(
                                            bottom: BorderSide(
                                              color: _gridBorder,
                                              width: 0.7,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          row.wilayah,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: const Color(0xFF111111),
                                            fontWeight: isProv
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),

                                // Scrollable numeric columns
                                Expanded(
                                  child: SingleChildScrollView(
                                    controller: _bodyHScroll,
                                    scrollDirection: Axis.horizontal,
                                    child: Column(
                                      children: List.generate(items.length, (i) {
                                        final row = items[i];
                                        final isProv = row.wilayah
                                            .toLowerCase()
                                            .contains('jawa tengah');
                                        return Container(
                                          color: i.isEven ? _rowLight : _rowAlt,
                                          child: Row(
                                            children: [
                                              _buildValueCell(
                                                _fmt(_num(row.apmsd_n1)),
                                                isBold: isProv,
                                              ),
                                              _buildValueCell(
                                                _fmt(_num(row.apmsmp_n1)),
                                                isBold: isProv,
                                              ),
                                              _buildValueCell(
                                                _fmt(_num(row.apmsma_n1)),
                                                isBold: isProv,
                                              ),
                                              _buildValueCell(
                                                _fmt(_num(row.apksd_n1)),
                                                isBold: isProv,
                                              ),
                                              _buildValueCell(
                                                _fmt(_num(row.apksmp_n1)),
                                                isBold: isProv,
                                              ),
                                              _buildValueCell(
                                                _fmt(_num(row.apksma_n1)),
                                                isBold: isProv,
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const CatatanPendidikanWidget(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class CatatanPendidikanWidget extends StatelessWidget {
  const CatatanPendidikanWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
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
    );
  }
}