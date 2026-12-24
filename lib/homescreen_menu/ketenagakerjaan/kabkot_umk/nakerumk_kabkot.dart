// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_umk/body_grafik_kenaikanumk_kabkota.dart';
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_umk/body_grafik_nakerumk_kabkota.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class RepositoryNakerKabkotUmk {
  final _baseURL = 'https://bps-3301-asap.my.id/api/nakerkabkot-umk';

  Future<List<ModelNakerKabkotUmk>> getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final items = (decoded['data'] as List)
            .map((item) => ModelNakerKabkotUmk.fromJson(item))
            .toList();
        items.sort((a, b) => a.id.compareTo(b.id));
        return items;
      }
    } catch (e) {
      // ignore: avoid_print
      print(e.toString());
    }
    return [];
  }
}

class ModelNakerKabkotUmk {
  final int id;
  final String wilayah;
  final String umk_n1;
  final String umk_n2;
  final String umk_n3;
  final String umk_n4;
  final String umk_n5;
  final String tahun;
  String keterangan;

  ModelNakerKabkotUmk({
    required this.id,
    required this.wilayah,
    required this.umk_n1,
    required this.umk_n2,
    required this.umk_n3,
    required this.umk_n4,
    required this.umk_n5,
    required this.tahun,
    required this.keterangan,
  });

  factory ModelNakerKabkotUmk.fromJson(Map<String, dynamic> json) {
    return ModelNakerKabkotUmk(
      id: (json['id'] as num?)?.toInt() ?? 0,
      wilayah: (json['wilayah'] ?? '').toString(),
      umk_n1: (json['umk_n1'] ?? '').toString(),
      umk_n2: (json['umk_n2'] ?? '').toString(),
      umk_n3: (json['umk_n3'] ?? '').toString(),
      umk_n4: (json['umk_n4'] ?? '').toString(),
      umk_n5: (json['umk_n5'] ?? '').toString(),
      tahun: (json['tahun'] ?? '').toString(),
      keterangan: (json['keterangan'] ?? '').toString(),
    );
  }
}

class NakerkabkotUmk extends StatefulWidget {
  const NakerkabkotUmk({super.key});

  @override
  State<NakerkabkotUmk> createState() => _NakerkabkotUmkState();
}

class _NakerkabkotUmkState extends State<NakerkabkotUmk> {
  final RepositoryNakerKabkotUmk _repository = RepositoryNakerKabkotUmk();
  late final Future<List<ModelNakerKabkotUmk>> _futureData =
      _repository.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _fabLavender = Color(0xFFE6E0F8);
  static const double _firstColWidth = 148.0;
  static const double _numColWidth = 112.0;
  static const double _regularRowHeight = 15.0;
  static const double _headerHeight = 42.0;
  static const double _tableSidePadding = 2.0;

  double _num(String? v) {
    if (v == null) return 0.0;
    return double.tryParse(v.replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => Format.convertTo((v ?? 0.0).round(), 0);

  List<String> _extractYears(String rawTahun) {
    if (rawTahun.length >= 24) {
      return [
        rawTahun.substring(0, 4),
        rawTahun.substring(5, 9),
        rawTahun.substring(10, 14),
        rawTahun.substring(15, 19),
        rawTahun.substring(20, 24),
      ];
    }
    final parts = rawTahun
        .split(RegExp(r'[^0-9]+'))
        .where((e) => e.isNotEmpty)
        .toList();
    return List.generate(
      5,
      (i) => i < parts.length ? parts[i] : 'UMK ${i + 1}',
    );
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
                    child: Icon(
                      Icons.download_rounded,
                      color: _bluePrimary,
                    ),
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
    return SizedBox(
      height: _headerHeight,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            strutStyle: const StrutStyle(
              fontSize: 13,
              height: 1.0,
              forceStrutHeight: true,
            ),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dataCell(
    String text, {
    required bool isNumeric,
    bool isBold = false,
  }) {
    return SizedBox(
      height: _regularRowHeight,
      child: Align(
        alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: const Color.fromARGB(255, 17, 17, 17),
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  AdaptiveTableColumn<ModelNakerKabkotUmk> _umkCol(
    String id,
    String title,
    String Function(ModelNakerKabkotUmk) getter,
  ) {
    return AdaptiveTableColumn<ModelNakerKabkotUmk>(
      id: id,
      title: title,
      width: _numColWidth,
      alignment: TableColumnAlignment.end,
      headerBuilder: (_) => _headerCell(title),
      valueFormatter: (v) => _fmt(v as double?),
      cellBuilder: (_, row) => _dataCell(
        _fmt(_num(getter(row))),
        isNumeric: true,
        isBold: row.wilayah.toLowerCase().contains('jawa tengah'),
      ),
    );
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
      body: FutureBuilder<List<ModelNakerKabkotUmk>>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }

          final items = List<ModelNakerKabkotUmk>.from(snapshot.data ?? const [])
            ..sort((a, b) => a.id.compareTo(b.id));
          if (items.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final years = _extractYears(items.first.tahun);
          final keterangan = items.first.keterangan;
          final double tableHeight = (screenHeight * 0.68).clamp(400.0, 620.0);

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _tableSidePadding,
                  ),
                  child: SizedBox(
                    height: tableHeight,
                    child: PopupMenuTheme(
                      data: const PopupMenuThemeData(
                        menuPadding: EdgeInsets.zero,
                      ),
                      child: AdaptiveTableLayout<ModelNakerKabkotUmk>(
                        key: ValueKey('umk_table_${items.length}_${items.first.id}'),
                        items: items,
                        isLoading:
                            snapshot.connectionState == ConnectionState.waiting,
                        layoutMode: TableLayoutMode.table,
                        fillHeight: true,
                        showPagination: false,
                        showSelection: false,
                        showSearch: false,
                        showPrint: false,
                        showExport: true,
                        density: TableDensity.compact,
                        exportOptions: TableExportOptions(
                          fileName: 'umk_kabkot_jateng',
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
                          rowBackgroundColor: const Color(0xFFF5FAFF),
                          alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                          useAlternateRows: true,
                        ),
                        columns: [
                          AdaptiveTableColumn<ModelNakerKabkotUmk>(
                            id: 'wilayah',
                            title: 'Kabupaten/Kota',
                            width: _firstColWidth,
                            pin: ColumnPin.start,
                            alignment: TableColumnAlignment.start,
                            headerBuilder: (_) => _headerCell('Kabupaten/\n''Kota'),
                            cellBuilder: (_, row) => _dataCell(
                              row.wilayah,
                              isNumeric: false,
                              isBold: row.wilayah
                                  .toLowerCase()
                                  .contains('jawa tengah'),
                            ),
                          ),
                          _umkCol('umk_n1', years[0], (d) => d.umk_n1),
                          _umkCol('umk_n2', years[1], (d) => d.umk_n2),
                          _umkCol('umk_n3', years[2], (d) => d.umk_n3),
                          _umkCol('umk_n4', years[3], (d) => d.umk_n4),
                          _umkCol('umk_n5', years[4], (d) => d.umk_n5),
                        ],
                        valueProviders: {
                          'wilayah': (d) => d.wilayah,
                          'umk_n1': (d) => _num(d.umk_n1).roundToDouble(),
                          'umk_n2': (d) => _num(d.umk_n2).roundToDouble(),
                          'umk_n3': (d) => _num(d.umk_n3).roundToDouble(),
                          'umk_n4': (d) => _num(d.umk_n4).roundToDouble(),
                          'umk_n5': (d) => _num(d.umk_n5).roundToDouble(),
                        },
                      ),
                    ),
                  ),
                ),
                const Divider(thickness: 1, color: Colors.black38),
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 2, 8, 2),
                  child: Text(
                    'Keterangan:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _bluePrimary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 12, 8),
                  child: Text(
                    keterangan,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.normal,
                    ),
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
              label: 'UMK',
              page: const BodyGrafikNakerumkkabkot(),
            ),
            _chartDialChild(
              label: 'Kenaikan UMK',
              page: const BodyGrafikKenaikanumkkabkot(),
            ),
          ],
          child: const Icon(Icons.bar_chart_sharp, size: 32),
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