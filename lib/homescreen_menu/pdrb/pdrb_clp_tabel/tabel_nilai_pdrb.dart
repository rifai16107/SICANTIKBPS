// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_nilai_pdrb.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class _NilaiPdrbRow {
  final String tahun;
  final double adhbMigas;
  final double adhkMigas;

  const _NilaiPdrbRow({
    required this.tahun,
    required this.adhbMigas,
    required this.adhkMigas,
  });
}

class TabelNilaiPdrb extends StatefulWidget {
  const TabelNilaiPdrb({super.key});

  @override
  State<TabelNilaiPdrb> createState() => _TabelNilaiPdrbState();
}

class _TabelNilaiPdrbState extends State<TabelNilaiPdrb> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryNilaiPdrb repositorynilaipdrb = RepositoryNilaiPdrb();
  late final Future<dynamic> _futureData;
  late TooltipBehavior tooltip;

  @override
  void initState() {
    super.initState();
    _futureData = repositorynilaipdrb.getData();
    tooltip = TooltipBehavior(enable: true);
  }

  double _parseDouble(dynamic raw) {
    final cleaned = (raw ?? '0').toString().replaceAll(',', '').trim();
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

  Widget _centeredHeader(String title) {
    return Center(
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
    );
  }

  AdaptiveTableColumn<_NilaiPdrbRow> _numCol(
    String id,
    String title,
    double width,
    double Function(_NilaiPdrbRow) getter,
  ) {
    return AdaptiveTableColumn<_NilaiPdrbRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _centeredHeader(title),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, 2),
      cellBuilder: (_, row) => Align(
        alignment: Alignment.centerRight,
        child: Text(
          Format.convertTo(getter(row), 2),
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            color: Color.fromARGB(255, 17, 17, 17),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder<dynamic>(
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

          final rawData = snapshot.data;
          final List<dynamic> isipdrb = rawData is List
              ? List<dynamic>.from(rawData)
              : const [];
          if (isipdrb.length < 5) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final String th1 = (isipdrb[0].tahun ?? '').toString();
          final String th2 = (isipdrb[1].tahun ?? '').toString();
          final String th3 = (isipdrb[2].tahun ?? '').toString();
          final String th4 = (isipdrb[3].tahun ?? '').toString();
          final String th5 = (isipdrb[4].tahun ?? '').toString();

          final double nilaiadhbmigas1 = _parseDouble(
            isipdrb[0].nilai_adhb_migas,
          );
          final double nilaiadhbmigas2 = _parseDouble(
            isipdrb[1].nilai_adhb_migas,
          );
          final double nilaiadhbmigas3 = _parseDouble(
            isipdrb[2].nilai_adhb_migas,
          );
          final double nilaiadhbmigas4 = _parseDouble(
            isipdrb[3].nilai_adhb_migas,
          );
          final double nilaiadhbmigas5 = _parseDouble(
            isipdrb[4].nilai_adhb_migas,
          );

          final double nilaiadhkmigas1 = _parseDouble(
            isipdrb[0].nilai_adhk_migas,
          );
          final double nilaiadhkmigas2 = _parseDouble(
            isipdrb[1].nilai_adhk_migas,
          );
          final double nilaiadhkmigas3 = _parseDouble(
            isipdrb[2].nilai_adhk_migas,
          );
          final double nilaiadhkmigas4 = _parseDouble(
            isipdrb[3].nilai_adhk_migas,
          );
          final double nilaiadhkmigas5 = _parseDouble(
            isipdrb[4].nilai_adhk_migas,
          );

          final List<_NilaiPdrbRow> tableRows = [
            _NilaiPdrbRow(
              tahun: th1,
              adhbMigas: nilaiadhbmigas1,
              adhkMigas: nilaiadhkmigas1,
            ),
            _NilaiPdrbRow(
              tahun: th2,
              adhbMigas: nilaiadhbmigas2,
              adhkMigas: nilaiadhkmigas2,
            ),
            _NilaiPdrbRow(
              tahun: th3,
              adhbMigas: nilaiadhbmigas3,
              adhkMigas: nilaiadhkmigas3,
            ),
            _NilaiPdrbRow(
              tahun: th4,
              adhbMigas: nilaiadhbmigas4,
              adhkMigas: nilaiadhkmigas4,
            ),
            _NilaiPdrbRow(
              tahun: th5,
              adhbMigas: nilaiadhbmigas5,
              adhkMigas: nilaiadhkmigas5,
            ),
          ];

          final List<_ChartData> chartData = [
            _ChartData(th1, nilaiadhbmigas1 / 1000, nilaiadhkmigas1 / 1000),
            _ChartData(th2, nilaiadhbmigas2 / 1000, nilaiadhkmigas2 / 1000),
            _ChartData(th3, nilaiadhbmigas3 / 1000, nilaiadhkmigas3 / 1000),
            _ChartData(th4, nilaiadhbmigas4 / 1000, nilaiadhkmigas4 / 1000),
            _ChartData(th5, nilaiadhbmigas5 / 1000, nilaiadhkmigas5 / 1000),
          ];

          final String exportFileName = th1.isNotEmpty && th5.isNotEmpty
              ? 'nilai_pdrb_${th1}_$th5'
              : 'nilai_pdrb';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 4,
                  ),
                  child: Text(
                    'Nilai PDRB Kabupaten Cilacap Atas Dasar Harga Berlaku (ADHB) dan Atas Dasar Harga Konstan (ADHK), (Milyar Rp), $th1-$th5',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(
                  height: 310,
                  width: screenWidth,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(
                      menuPadding: EdgeInsets.zero,
                    ),
                    child: AdaptiveTableLayout<_NilaiPdrbRow>(
                      key: ValueKey('nilai_pdrb_table_${th1}_$th5'),
                      items: tableRows,
                      rowKey: (row) => row.tahun,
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
                        AdaptiveTableColumn<_NilaiPdrbRow>(
                          id: 'tahun',
                          title: 'Tahun',
                          width: screenWidth * 0.26,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (_) => _centeredHeader('Tahun'),
                          cellBuilder: (_, row) => Align(
                            alignment: Alignment.center,
                            child: Text(
                              row.tahun,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          ),
                        ),
                        _numCol(
                          'adhb',
                          'PDRB ADHB',
                          screenWidth * 0.36,
                          (r) => r.adhbMigas,
                        ),
                        _numCol(
                          'adhk',
                          'PDRB ADHK',
                          screenWidth * 0.36,
                          (r) => r.adhkMigas,
                        ),
                      ],
                      valueProviders: {
                        'tahun': (r) => r.tahun,
                        'adhb': (r) => r.adhbMigas,
                        'adhk': (r) => r.adhkMigas,
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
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
                const Divider(thickness: 2),
                SizedBox(
                  height: screenHeight * 0.48,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Nilai PDRB ADHB dan ADHK Kabupaten Cilacap\n'
                          '(Milyar Rp), $th1-$th5',
                      alignment: ChartAlignment.center,
                      textStyle: const TextStyle(
                        color: Color.fromARGB(255, 10, 10, 10),
                        fontFamily: 'Roboto',
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    primaryXAxis: CategoryAxis(),
                    legend: Legend(
                      overflowMode: LegendItemOverflowMode.wrap,
                      textStyle: const TextStyle(fontSize: 11),
                      isVisible: true,
                      position: LegendPosition.bottom,
                    ),
                    primaryYAxis: NumericAxis(
                      title: AxisTitle(
                        text: '',
                        textStyle: const TextStyle(
                          color: Color.fromARGB(255, 10, 10, 10),
                          fontFamily: 'Roboto',
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      axisLabelFormatter: (AxisLabelRenderDetails args) {
                        if (args.value < 0) {
                          return ChartAxisLabel(
                            args.value.abs().toString().replaceAll(
                              RegExp(r'[-.]0'),
                              'K',
                            ),
                            args.textStyle,
                          );
                        }
                        return ChartAxisLabel('${args.text}K', args.textStyle);
                      },
                      numberFormat: NumberFormat.decimalPattern(),
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 200,
                      interval: 50,
                    ),
                    tooltipBehavior: tooltip,
                    series: <CartesianSeries>[
                      LineSeries<_ChartData, String>(
                        dataSource: chartData,
                        xValueMapper: (_ChartData d, _) => d.x,
                        yValueMapper: (_ChartData d, _) => d.y,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          shape: DataMarkerType.diamond,
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          labelAlignment: ChartDataLabelAlignment.top,
                          textStyle: TextStyle(fontSize: 9),
                        ),
                        name: 'PDRB ADHB',
                        color: const Color.fromARGB(255, 240, 164, 50),
                      ),
                      LineSeries<_ChartData, String>(
                        dataSource: chartData,
                        xValueMapper: (_ChartData d, _) => d.x,
                        yValueMapper: (_ChartData d, _) => d.y1,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          shape: DataMarkerType.circle,
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          labelAlignment: ChartDataLabelAlignment.bottom,
                          textStyle: TextStyle(fontSize: 9),
                        ),
                        name: 'PDRB ADHK',
                        color: const Color.fromARGB(255, 170, 240, 80),
                      ),
                    ],
                  ),
                ),
                const Text(
                  ' Sentuh legenda untuk mengaktifkan/non aktifkan series',
                  style: TextStyle(
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                const Divider(indent: 5, color: Colors.transparent),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChartData {
  _ChartData(this.x, this.y, this.y1);
  final String x;
  final double? y;
  final double? y1;
}
