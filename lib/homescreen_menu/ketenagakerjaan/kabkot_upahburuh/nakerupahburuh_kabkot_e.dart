// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_upahburuh/body_grafik_upahlaki_kabkota.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_upahburuh/body_grafik_upahlkpr_kabkota.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_upahburuh/body_grafik_upahperempuan_kabkota.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

// ======================= MODEL & REPOSITORY =======================

class RepositoryNakerKabkotUpah {
  static const String _baseURL =
      'https://bps-3301-asap.my.id/api/nakerkabkot-upahburuh';

  Future<List<ModelNakerKabkotUpah>> getData() async {
    final response = await http.get(Uri.parse(_baseURL));
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final list = (decoded['data'] as List? ?? const []);
      return list
          .map(
            (item) =>
                ModelNakerKabkotUpah.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }
    throw Exception('Gagal memuat data upah buruh (${response.statusCode}).');
  }
}

class ModelNakerKabkotUpah {
  final int id;
  final String wilayah;
  final String lk_n5;
  final String pr_n5;
  final String lkpr_n5;
  final String tahun;
  final String keterangan;

  const ModelNakerKabkotUpah({
    required this.id,
    required this.wilayah,
    required this.lk_n5,
    required this.pr_n5,
    required this.lkpr_n5,
    required this.tahun,
    required this.keterangan,
  });

  factory ModelNakerKabkotUpah.fromJson(Map<String, dynamic> json) {
    return ModelNakerKabkotUpah(
      id: (json['id'] as num?)?.toInt() ?? 0,
      wilayah: (json['wilayah'] ?? '').toString(),
      lk_n5: (json['lk_n5'] ?? '0').toString(),
      pr_n5: (json['pr_n5'] ?? '0').toString(),
      lkpr_n5: (json['lkpr_n5'] ?? '0').toString(),
      tahun: (json['tahun'] ?? '').toString(),
      keterangan: (json['keterangan'] ?? '').toString(),
    );
  }
}

class UpahKabkotRow {
  final String wilayah;
  final double lkRupiah;
  final double prRupiah;
  final double lkprRupiah;
  final bool isSummary;

  const UpahKabkotRow({
    required this.wilayah,
    required this.lkRupiah,
    required this.prRupiah,
    required this.lkprRupiah,
    this.isSummary = false,
  });
}

// ======================= UI WIDGET =======================

class NakerkabkotUpahE extends StatefulWidget {
  const NakerkabkotUpahE({super.key});

  @override
  State<NakerkabkotUpahE> createState() => _NakerkabkotUpahEState();
}

class _NakerkabkotUpahEState extends State<NakerkabkotUpahE> {
  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _footnoteBg = Color(0xFFFCF6F9);
  static const Color _fabLavender = Color(0xFFE6E0F8);

  final RepositoryNakerKabkotUpah _repository = RepositoryNakerKabkotUpah();
  late final Future<List<ModelNakerKabkotUpah>> _futureData =
      _repository.getData();

  double _parseValue(String raw) {
    final cleaned = raw.replaceAll(',', '').trim();
    return (double.tryParse(cleaned) ?? 0.0).roundToDouble();
  }

  String _extractYear(List<ModelNakerKabkotUpah> items) {
    if (items.isEmpty) return '';
    final raw = items.first.tahun.trim();
    if (raw.length >= 24) return raw.substring(20, 24);
    return raw;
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
      final numPattern = RegExp(r'(?<![A-Za-z0-9_])-?\d+\.\d+');
      final cleaned = rawText.replaceAllMapped(numPattern, (m) {
        final parsed = double.tryParse(m.group(0)!);
        return parsed == null ? m.group(0)! : parsed.round().toString();
      });
      return Uint8List.fromList(utf8.encode(cleaned));
    }

    final isXlsx = name.endsWith('.xlsx') || fmtStr.contains('xlsx');
    if (isXlsx) {
      try {
        return _forceZeroDecimalsInXlsx(bytes);
      } catch (_) {
        return bytes;
      }
    }

    return bytes;
  }

  Uint8List _forceZeroDecimalsInXlsx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    final output = Archive();

    final decimalFormatCodeRegex = RegExp(r'0\.0+');
    final numFmtIdAttrRegex = RegExp(r'numFmtId="(2|4)"');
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
        xml = xml.replaceAllMapped(
          RegExp(r'formatCode="([^"]*)"'),
          (m) {
            final cleaned = m.group(1)!.replaceAll(decimalFormatCodeRegex, '0');
            return 'formatCode="$cleaned"';
          },
        );
        xml = xml.replaceAllMapped(numFmtIdAttrRegex, (_) => 'numFmtId="0"');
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
            return '${vMatch.group(1)}${parsed.round()}${vMatch.group(3)}';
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

  List<UpahKabkotRow> _mapRows(List<ModelNakerKabkotUpah> rawList) {
    final List<UpahKabkotRow> rows = [];
    final int kabkotCount = rawList.length >= 35 ? 35 : rawList.length;

    for (int i = 0; i < kabkotCount; i++) {
      final item = rawList[i];
      rows.add(
        UpahKabkotRow(
          wilayah: item.wilayah,
          lkRupiah: _parseValue(item.lk_n5),
          prRupiah: _parseValue(item.pr_n5),
          lkprRupiah: _parseValue(item.lkpr_n5),
        ),
      );
    }

    if (rawList.length >= 36) {
      final prov = rawList[35];
      rows.add(
        UpahKabkotRow(
          wilayah: prov.wilayah,
          lkRupiah: _parseValue(prov.lk_n5),
          prRupiah: _parseValue(prov.pr_n5),
          lkprRupiah: _parseValue(prov.lkpr_n5),
          isSummary: true,
        ),
      );
    }

    return rows;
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

  void _openChartPage(Widget page) {
    Navigator.push(
      context,
      CustomPageRoute(
        child: page,
        direction: AxisDirection.left,
      ),
    );
  }

  Widget _centeredHeader(String title, {double leftPadding = 0}) {
    return Padding(
      padding: EdgeInsets.only(left: leftPadding),
      child: Center(
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  AdaptiveTableColumn<UpahKabkotRow> _numCol(
    String id,
    String title,
    double width,
    double Function(UpahKabkotRow) getter,
  ) {
    return AdaptiveTableColumn<UpahKabkotRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _centeredHeader(title),
      valueFormatter: (v) => Format.convertTo((v as double?)?.round() ?? 0, 0),
      cellBuilder: (_, row) {
        final isBold = row.isSummary;
        return Align(
          alignment: Alignment.centerRight,
          child: Text(
            Format.convertTo(getter(row).round(), 0),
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

  SpeedDialChild _chartDialChild({
    required String label,
    required Widget page,
  }) {
    return SpeedDialChild(
      backgroundColor: _fabLavender,
      foregroundColor: _bluePrimary,
      elevation: 3,
      child: const Icon(Icons.bar_chart_rounded, size: 20),
      onTap: () => _openChartPage(page),
      label: label,
      labelBackgroundColor: Colors.black87,
      labelStyle: const TextStyle(color: Colors.white, fontSize: 10.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder<List<ModelNakerKabkotUpah>>(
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

          final rawList = snapshot.data ?? const <ModelNakerKabkotUpah>[];
          if (rawList.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final rows = _mapRows(rawList);
          final year = _extractYear(rawList);
          final exportFileName = year.isNotEmpty
              ? 'naker_kabkot_upah_$year'
              : 'naker_kabkot_upah';
          final keterangan = rawList.first.keterangan;
          final double tableHeight = (screenHeight * 0.55).clamp(280.0, 420.0);

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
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
                              child: AdaptiveTableLayout<UpahKabkotRow>(
                                key: ValueKey(
                                  'upah_table_${rows.length}_${rows.first.wilayah}',
                                ),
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
                                  AdaptiveTableColumn<UpahKabkotRow>(
                                    id: 'wilayah',
                                    title: 'Kabupaten/Kota',
                                    width: tableWidth * 0.38,
                                    pin: ColumnPin.start,
                                    alignment: TableColumnAlignment.center,
                                    headerBuilder: (_) =>
                                        _centeredHeader('Kabupaten/\nKota'),
                                    cellBuilder: (_, row) {
                                      return Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          row.wilayah,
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
                                  _numCol(
                                    'lk',
                                    'Lk',
                                    tableWidth * 0.28,
                                    (r) => r.lkRupiah,
                                  ),
                                  _numCol(
                                    'pr',
                                    'Pr',
                                    tableWidth * 0.28,
                                    (r) => r.prRupiah,
                                  ),
                                  _numCol(
                                    'lkpr',
                                    'Lk+Pr',
                                    tableWidth * 0.30,
                                    (r) => r.lkprRupiah,
                                  ),
                                ],
                                valueProviders: {
                                  'wilayah': (r) => r.wilayah,
                                  'lk': (r) => r.lkRupiah.roundToDouble(),
                                  'pr': (r) => r.prRupiah.roundToDouble(),
                                  'lkpr': (r) => r.lkprRupiah.roundToDouble(),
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
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: _footnoteBg,
                    border: Border(
                      top: BorderSide(color: Colors.black38, width: 0.8),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(10, 8, 88, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RichText(
                        text: const TextSpan(
                          text: 'Sumber: ',
                          style: TextStyle(
                            color: Color(0xFF1F2937),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          children: [
                            TextSpan(
                              text: 'Survei Angkatan Kerja Nasional (Sakernas)',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'Keterangan:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      if (keterangan.isNotEmpty)
                        Text(
                          keterangan,
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.25,
                            color: Color(0xFF374151),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: SpeedDial(
          mini: true,
          elevation: 2,
          backgroundColor: _fabLavender,
          foregroundColor: _bluePrimary,
          activeBackgroundColor: const Color(0xFFD6CEF2),
          activeForegroundColor: _bluePrimary,
          direction: SpeedDialDirection.up,
          closeManually: false,
          children: [
            _chartDialChild(
              label: 'Upah Lk',
              page: const BodyGrafikUpahlkkabkot(),
            ),
            _chartDialChild(
              label: 'Upah Pr',
              page: const BodyGrafikUpahprabkot(),
            ),
            _chartDialChild(
              label: 'Upah Lk+Pr',
              page: const BodyGrafikUpahlkprkabkot(),
            ),
          ],
          child: const Icon(Icons.bar_chart_rounded, size: 32),
        ),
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