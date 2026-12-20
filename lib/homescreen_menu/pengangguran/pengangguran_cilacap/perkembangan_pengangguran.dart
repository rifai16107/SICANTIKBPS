// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_tenaga_kerja_tpt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class _TptRow {
  final String tahun;
  final double tpak;
  final double tpt;

  const _TptRow({
    required this.tahun,
    required this.tpak,
    required this.tpt,
  });
}

class PerkembanganPengangguran extends StatefulWidget {
  const PerkembanganPengangguran({super.key});

  @override
  State<PerkembanganPengangguran> createState() =>
      _PerkembanganPengangguranState();
}

class _PerkembanganPengangguranState extends State<PerkembanganPengangguran> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryPengangguran repositorypengangguran = RepositoryPengangguran();
  late final Future<dynamic> _futureData;
  late TooltipBehavior tooltip;

  @override
  void initState() {
    super.initState();
    _futureData = repositorypengangguran.getData();
    tooltip = TooltipBehavior(enable: true);
  }

  String _safeYear(dynamic item) {
    final createdAt = (item.created_at ?? '').toString().trim();
    if (createdAt.length >= 4) return createdAt.substring(0, 4);
    return createdAt;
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

  AdaptiveTableColumn<_TptRow> _numCol(
    String id,
    String title,
    double width,
    double Function(_TptRow) getter,
  ) {
    return AdaptiveTableColumn<_TptRow>(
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
      appBar: AppBar(
        title: const Text(
          'PENGANGGURAN',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
        ),
      ),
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
          final List<dynamic> isipengangguran = rawData is List
              ? List<dynamic>.from(rawData)
              : const [];
          if (isipengangguran.length < 5) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final String th1 = _safeYear(isipengangguran[0]);
          final String th2 = _safeYear(isipengangguran[1]);
          final String th3 = _safeYear(isipengangguran[2]);
          final String th4 = _safeYear(isipengangguran[3]);
          final String th5 = _safeYear(isipengangguran[4]);

          final double Tpak1 = _parseDouble(isipengangguran[0].tpak);
          final double Tpak2 = _parseDouble(isipengangguran[1].tpak);
          final double Tpak3 = _parseDouble(isipengangguran[2].tpak);
          final double Tpak4 = _parseDouble(isipengangguran[3].tpak);
          final double Tpak5 = _parseDouble(isipengangguran[4].tpak);

          final double Tpt1 = _parseDouble(isipengangguran[0].tpt);
          final double Tpt2 = _parseDouble(isipengangguran[1].tpt);
          final double Tpt3 = _parseDouble(isipengangguran[2].tpt);
          final double Tpt4 = _parseDouble(isipengangguran[3].tpt);
          final double Tpt5 = _parseDouble(isipengangguran[4].tpt);

          final List<_TptRow> tableRows = [
            _TptRow(tahun: th1, tpak: Tpak1, tpt: Tpt1),
            _TptRow(tahun: th2, tpak: Tpak2, tpt: Tpt2),
            _TptRow(tahun: th3, tpak: Tpak3, tpt: Tpt3),
            _TptRow(tahun: th4, tpak: Tpak4, tpt: Tpt4),
            _TptRow(tahun: th5, tpak: Tpak5, tpt: Tpt5),
          ];

          final List<_ChartData> chartData = [
            _ChartData(th1, Tpak1, Tpt1),
            _ChartData(th2, Tpak2, Tpt2),
            _ChartData(th3, Tpak3, Tpt3),
            _ChartData(th4, Tpak4, Tpt4),
            _ChartData(th5, Tpak5, Tpt5),
          ];

          final String exportFileName = th1.isNotEmpty && th5.isNotEmpty
              ? 'perkembangan_pengangguran_${th1}_$th5'
              : 'perkembangan_pengangguran';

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
                    'Tingkat Partisipasi Angkatan Kerja (TPAK) dan Tingkat Pengangguran Terbuka (TPT) Kabupaten Cilacap, $th1-$th5',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(
                  height: 310,
                  width: screenWidth,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(menuPadding: EdgeInsets.zero),
                    child: AdaptiveTableLayout<_TptRow>(
                      key: ValueKey('tpt_table_${th1}_$th5'),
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
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                      columns: [
                        AdaptiveTableColumn<_TptRow>(
                          id: 'tahun',
                          title: 'Tahun',
                          width: screenWidth * 0.30,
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
                        _numCol('tpak', 'TPAK', screenWidth * 0.33, (r) => r.tpak),
                        _numCol('tpt', 'TPT', screenWidth * 0.33, (r) => r.tpt),
                      ],
                      valueProviders: {
                        'tahun': (r) => r.tahun,
                        'tpak': (r) => r.tpak,
                        'tpt': (r) => r.tpt,
                      },
                    ),
                  ),
                ),
                const Divider(thickness: 2),
                SizedBox(
                  height: screenHeight * 0.60,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Tingkat Partisipasi Angkatan Kerja (TPAK) dan Tingkat Pengangguran Terbuka (TPT) Kabupaten Cilacap, $th1-$th5',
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
                      edgeLabelPlacement: EdgeLabelPlacement.shift,
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 100,
                      interval: 20,
                    ),
                    axes: <ChartAxis>[
                      NumericAxis(
                        opposedPosition: true,
                        labelStyle: const TextStyle(
                          color: Color.fromARGB(255, 18, 21, 214),
                        ),
                        name: 'secondaryYAxis',
                        majorGridLines: const MajorGridLines(width: 0),
                        minimum: 0,
                        interval: 3,
                      ),
                    ],
                    tooltipBehavior: tooltip,
                    series: <CartesianSeries>[
                      ColumnSeries<_ChartData, String>(
                        dataSource: chartData,
                        xValueMapper: (_ChartData d, _) => d.x,
                        yValueMapper: (_ChartData d, _) => d.y,
                        dataLabelSettings: const DataLabelSettings(
                          labelPosition: ChartDataLabelPosition.inside,
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        name: 'TPAK',
                        color: const Color.fromARGB(255, 240, 164, 50),
                      ),
                      LineSeries<_ChartData, String>(
                        dataSource: chartData,
                        xValueMapper: (_ChartData d, _) => d.x,
                        yValueMapper: (_ChartData d, _) => d.y1,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          shape: DataMarkerType.diamond,
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          labelPosition: ChartDataLabelPosition.outside,
                          isVisible: true,
                          textStyle: TextStyle(
                            fontSize: 11,
                            color: Color.fromARGB(255, 18, 21, 214),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        width: 3,
                        yAxisName: 'secondaryYAxis',
                        name: 'TPT',
                        color: const Color.fromARGB(255, 18, 21, 214),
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