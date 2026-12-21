// ignore_for_file: library_private_types_in_public_api, prefer_interpolation_to_compose_strings, camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_ipm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class _IpmRow {
  final String rincian;
  final double v1;
  final double v2;
  final double v3;
  final double v4;
  final double v5;
  final int decimals;
  final bool isSummary;

  const _IpmRow({
    required this.rincian,
    required this.v1,
    required this.v2,
    required this.v3,
    required this.v4,
    required this.v5,
    this.decimals = 2,
    this.isSummary = false,
  });
}

class IpmKabContent extends StatefulWidget {
  const IpmKabContent({Key? key}) : super(key: key);

  @override
  _IpmKabContentState createState() => _IpmKabContentState();
}

class _IpmKabContentState extends State<IpmKabContent> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryIpm repositoryipm = RepositoryIpm();
  late final Future<dynamic> _futureData;

  late List<_ChartData> data;
  late List<_ChartData1> data1;
  late List<_ChartData2> data2;
  late List<_ChartData3> data3;
  late TooltipBehavior tooltip;
  late TooltipBehavior tooltip1;
  late TooltipBehavior tooltip2;
  late TooltipBehavior tooltip3;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryipm.getData();
    tooltip = TooltipBehavior(enable: true);
    tooltip1 = TooltipBehavior(enable: true);
    tooltip2 = TooltipBehavior(enable: true);
    tooltip3 = TooltipBehavior(enable: true);
  }

  double _parseDouble(dynamic raw) {
    final cleaned = (raw ?? '0').toString().replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  bool _isPengeluaranRow(String label) {
    final normalized = label.toLowerCase().replaceAll('"', '').trim();
    return normalized.contains('pengeluaran per kapita');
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
        final decimals = _isPengeluaranRow(cols.first) ? 3 : 2;
        for (int i = 1; i < cols.length; i++) {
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

  Set<int> _findPengeluaranSharedStringIndices(String sharedStringsXml) {
    final indices = <int>{};
    final siRegex = RegExp(r'<si\b[^>]*>([\s\S]*?)</si>');
    final textTagRegex = RegExp(r'<t[^>]*>([\s\S]*?)</t>');
    int i = 0;
    for (final match in siRegex.allMatches(sharedStringsXml)) {
      final inner = match.group(1) ?? '';
      final text = textTagRegex
          .allMatches(inner)
          .map((t) => t.group(1) ?? '')
          .join()
          .replaceAll('&amp;', '&');
      if (_isPengeluaranRow(text)) {
        indices.add(i);
      }
      i++;
    }
    return indices;
  }

  Uint8List _forceTwoDecimalsInXlsx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    final output = Archive();

    final decimalFormatCodeRegex = RegExp(r'0\.0+');
    final numFmtIdAttrRegex = RegExp(r'numFmtId="(0|2|4)"');
    final rowTagRegex = RegExp(r'<row\b([^>]*)>([\s\S]*?)</row>');
    final cellTagRegex = RegExp(r'<c\b([^>]*)>([\s\S]*?)</c>');
    final vTagRegex = RegExp(r'(<v[^>]*>)([^<]+)(</v>)');
    final sharedIdxRegex = RegExp(
      r'\bsharedStrings\.xml$',
      caseSensitive: false,
    );
    final numberRegex = RegExp(r'^-?\d+(?:\.\d+)?$');
    final firstColRegex = RegExp(r'\br="A\d+"');

    Set<int> pengeluaranSharedIndices = <int>{};
    for (final file in archive) {
      if (file.isFile &&
          (file.name == 'xl/sharedStrings.xml' ||
              sharedIdxRegex.hasMatch(file.name))) {
        final xml = utf8.decode(
          file.content as List<int>,
          allowMalformed: true,
        );
        pengeluaranSharedIndices = _findPengeluaranSharedStringIndices(xml);
        break;
      }
    }

    for (final file in archive) {
      if (!file.isFile) {
        output.addFile(file);
        continue;
      }

      final dataBytes = file.content as List<int>;
      final path = file.name;

      if (path == 'xl/styles.xml') {
        var xml = utf8.decode(dataBytes, allowMalformed: true);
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
        var xml = utf8.decode(dataBytes, allowMalformed: true);
        xml = xml.replaceAllMapped(rowTagRegex, (rowMatch) {
          final rowAttrs = rowMatch.group(1) ?? '';
          final rowInner = rowMatch.group(2) ?? '';

          bool isPengeluaranRow = false;
          for (final cellMatch in cellTagRegex.allMatches(rowInner)) {
            final cAttrs = cellMatch.group(1) ?? '';
            final cInner = cellMatch.group(2) ?? '';
            if (firstColRegex.hasMatch(cAttrs)) {
              if (cAttrs.contains('t="inlineStr"') &&
                  _isPengeluaranRow(cInner)) {
                isPengeluaranRow = true;
                break;
              }
              if (cAttrs.contains('t="s"')) {
                final vMatch = vTagRegex.firstMatch(cInner);
                final idx = int.tryParse(vMatch?.group(2)?.trim() ?? '');
                if (idx != null && pengeluaranSharedIndices.contains(idx)) {
                  isPengeluaranRow = true;
                  break;
                }
              }
            }
          }

          final decimals = isPengeluaranRow ? 3 : 2;
          final updatedRowInner = rowInner.replaceAllMapped(cellTagRegex, (
            match,
          ) {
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
              return '${vMatch.group(1)}${parsed.toStringAsFixed(decimals)}${vMatch.group(3)}';
            });

            return '<c$attrs>$updatedInner</c>';
          });

          return '<row$rowAttrs>$updatedRowInner</row>';
        });
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }

      output.addFile(ArchiveFile(path, dataBytes.length, dataBytes));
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

  Widget _centeredHeader(String title, {bool singleLine = false}) {
    return Center(
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: singleLine ? 1 : 2,
        softWrap: !singleLine,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13.5,
          color: Colors.white,
        ),
      ),
    );
  }

  AdaptiveTableColumn<_IpmRow> _numCol(
    String id,
    String title,
    double width,
    double Function(_IpmRow) getter,
  ) {
    return AdaptiveTableColumn<_IpmRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _centeredHeader(title, singleLine: true),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, 2),
      cellBuilder: (_, row) => Container(
        width: width,
        constraints: const BoxConstraints(minHeight: 0),
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        alignment: Alignment.centerRight,
        child: Text(
          Format.convertTo(getter(row), row.decimals),
          textAlign: TextAlign.right,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: row.isSummary ? FontWeight.bold : FontWeight.normal,
            color: const Color.fromARGB(255, 17, 17, 17),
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
    final screenWidth =
        MediaQuery.of(context).size.width -
        MediaQuery.of(context).padding.left -
        MediaQuery.of(context).padding.right;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black87,
        title: const Text(
          'Indeks Pembangunan Manusia (IPM)',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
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
          final List<dynamic> isiipm = rawData is List
              ? List<dynamic>.from(rawData)
              : const [];
          if (isiipm.length <= 19) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final String tahun1 = (isiipm[15].tahun ?? '').toString();
          final String tahun2 = (isiipm[16].tahun ?? '').toString();
          final String tahun3 = (isiipm[17].tahun ?? '').toString();
          final String tahun4 = (isiipm[18].tahun ?? '').toString();
          final String tahun5 = (isiipm[19].tahun ?? '').toString();

          final double rls1 = _parseDouble(isiipm[15].rls);
          final double rls2 = _parseDouble(isiipm[16].rls);
          final double rls3 = _parseDouble(isiipm[17].rls);
          final double rls4 = _parseDouble(isiipm[18].rls);
          final double rls5 = _parseDouble(isiipm[19].rls);

          final double hls1 = _parseDouble(isiipm[15].hls);
          final double hls2 = _parseDouble(isiipm[16].hls);
          final double hls3 = _parseDouble(isiipm[17].hls);
          final double hls4 = _parseDouble(isiipm[18].hls);
          final double hls5 = _parseDouble(isiipm[19].hls);

          final double ppp1 = _parseDouble(isiipm[15].ppp);
          final double ppp2 = _parseDouble(isiipm[16].ppp);
          final double ppp3 = _parseDouble(isiipm[17].ppp);
          final double ppp4 = _parseDouble(isiipm[18].ppp);
          final double ppp5 = _parseDouble(isiipm[19].ppp);

          final double uhhlf1 = _parseDouble(isiipm[15].uhh_lfsp2020);
          final double uhhlf2 = _parseDouble(isiipm[16].uhh_lfsp2020);
          final double uhhlf3 = _parseDouble(isiipm[17].uhh_lfsp2020);
          final double uhhlf4 = _parseDouble(isiipm[18].uhh_lfsp2020);
          final double uhhlf5 = _parseDouble(isiipm[19].uhh_lfsp2020);

          final double ipmlf1 = _parseDouble(isiipm[15].ipm_lfsp2020);
          final double ipmlf2 = _parseDouble(isiipm[16].ipm_lfsp2020);
          final double ipmlf3 = _parseDouble(isiipm[17].ipm_lfsp2020);
          final double ipmlf4 = _parseDouble(isiipm[18].ipm_lfsp2020);
          final double ipmlf5 = _parseDouble(isiipm[19].ipm_lfsp2020);

          final List<_IpmRow> tableRows = [
            _IpmRow(
              rincian: 'UHH (tahun)',
              v1: uhhlf1,
              v2: uhhlf2,
              v3: uhhlf3,
              v4: uhhlf4,
              v5: uhhlf5,
              decimals: 2,
            ),
            _IpmRow(
              rincian: 'RLS (tahun)',
              v1: rls1,
              v2: rls2,
              v3: rls3,
              v4: rls4,
              v5: rls5,
              decimals: 2,
            ),
            _IpmRow(
              rincian: 'HLS (tahun)',
              v1: hls1,
              v2: hls2,
              v3: hls3,
              v4: hls4,
              v5: hls5,
              decimals: 2,
            ),
            _IpmRow(
              rincian: 'Pengeluaran per Kapita (juta rp)',
              v1: ppp1,
              v2: ppp2,
              v3: ppp3,
              v4: ppp4,
              v5: ppp5,
              decimals: 3,
            ),
            _IpmRow(
              rincian: 'IPM',
              v1: ipmlf1,
              v2: ipmlf2,
              v3: ipmlf3,
              v4: ipmlf4,
              v5: ipmlf5,
              decimals: 2,
              isSummary: true,
            ),
          ];

          data = [
            _ChartData(tahun1, ipmlf1),
            _ChartData(tahun2, ipmlf2),
            _ChartData(tahun3, ipmlf3),
            _ChartData(tahun4, ipmlf4),
            _ChartData(tahun5, ipmlf5),
          ];
          data1 = [
            _ChartData1(tahun1, uhhlf1),
            _ChartData1(tahun2, uhhlf2),
            _ChartData1(tahun3, uhhlf3),
            _ChartData1(tahun4, uhhlf4),
            _ChartData1(tahun5, uhhlf5),
          ];
          data2 = [
            _ChartData2(tahun1, hls1, rls1),
            _ChartData2(tahun2, hls2, rls2),
            _ChartData2(tahun3, hls3, rls3),
            _ChartData2(tahun4, hls4, rls4),
            _ChartData2(tahun5, hls5, rls5),
          ];
          data3 = [
            _ChartData3(tahun1, ppp1),
            _ChartData3(tahun2, ppp2),
            _ChartData3(tahun3, ppp3),
            _ChartData3(tahun4, ppp4),
            _ChartData3(tahun5, ppp5),
          ];

          final String exportFileName = tahun1.isNotEmpty && tahun5.isNotEmpty
              ? 'ipm_kab_cilacap_${tahun1}_$tahun5'
              : 'ipm_kab_cilacap';

          // Columns 2..6 (years) wide enough to stay on 1 line without wrapping
          final double colYearWidth = (screenWidth * 0.25).clamp(84.0, 140.0);
          final double rincianColWidth = (screenWidth * 0.44).clamp(
            150.0,
            220.0,
          );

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
                    'Indeks Pembangunan Manusia Kabupaten Cilacap\nTahun $tahun1-$tahun5',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(
                  height: 340,
                  width: screenWidth,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(
                      menuPadding: EdgeInsets.zero,
                    ),
                    child: AdaptiveTableLayout<_IpmRow>(
                      key: ValueKey('ipm_table_${tahun1}_$tahun5'),
                      items: tableRows,
                      rowKey: (row) => row.rincian,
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
                        AdaptiveTableColumn<_IpmRow>(
                          id: 'rincian',
                          title: 'IPM & Komponennya',
                          width: rincianColWidth,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (_) =>
                              _centeredHeader('IPM &\nKomponennya'),
                          cellBuilder: (_, row) => Container(
                            width: rincianColWidth,
                            constraints: const BoxConstraints(minHeight: 0),
                            color: Colors.transparent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 1,
                            ),
                            alignment: Alignment.centerLeft,
                            child: Text(
                              row.rincian,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: row.isSummary
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: const Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          ),
                        ),
                        _numCol('th1', tahun1, colYearWidth, (r) => r.v1),
                        _numCol('th2', tahun2, colYearWidth, (r) => r.v2),
                        _numCol('th3', tahun3, colYearWidth, (r) => r.v3),
                        _numCol('th4', tahun4, colYearWidth, (r) => r.v4),
                        _numCol('th5', tahun5, colYearWidth, (r) => r.v5),
                      ],
                      valueProviders: {
                        'rincian': (r) => r.rincian,
                        'th1': (r) => r.v1,
                        'th2': (r) => r.v2,
                        'th3': (r) => r.v3,
                        'th4': (r) => r.v4,
                        'th5': (r) => r.v5,
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Sumber Data :\n'
                    'Survei Sosial Ekonomi Nasional (Susenas)\n'
                    'Catatan: UHH dihitung dari hasil LF SP2020)',
                    style: TextStyle(fontSize: 10.5, color: Colors.black),
                  ),
                ),
                const Divider(thickness: 2),

                // Grafik IPM
                SizedBox(
                  height: screenHeight * 0.40,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Indeks Pembangunan Manusia (IPM) Kabupaten Cilacap\n'
                          '$tahun1-$tahun5',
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
                      isVisible: false,
                      position: LegendPosition.bottom,
                    ),
                    primaryYAxis: NumericAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 100,
                      interval: 20,
                    ),
                    tooltipBehavior: tooltip,
                    series: <CartesianSeries>[
                      LineSeries<_ChartData, String>(
                        dataSource: data,
                        xValueMapper: (_ChartData data, _) => data.x,
                        yValueMapper: (_ChartData data, _) => data.y,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          shape: DataMarkerType.diamond,
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        width: 3,
                        name: 'IPM',
                        color: const Color.fromARGB(255, 6, 37, 211),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  color: Color.fromARGB(255, 233, 215, 215),
                  height: 10,
                  thickness: 4,
                ),

                // Grafik UHH
                SizedBox(
                  height: screenHeight * 0.40,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Usia Harapan Hidup (UHH) Kabupaten Cilacap\n'
                          '$tahun1-$tahun5 (tahun)',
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
                      isVisible: false,
                      position: LegendPosition.bottom,
                    ),
                    primaryYAxis: NumericAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 100,
                      interval: 20,
                    ),
                    tooltipBehavior: tooltip1,
                    series: <CartesianSeries>[
                      LineSeries<_ChartData1, String>(
                        dataSource: data1,
                        xValueMapper: (_ChartData1 data1, _) => data1.x,
                        yValueMapper: (_ChartData1 data1, _) => data1.y,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          shape: DataMarkerType.diamond,
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        width: 3,
                        name: 'UHH',
                        color: const Color.fromARGB(255, 9, 168, 89),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  color: Color.fromARGB(255, 233, 215, 215),
                  height: 10,
                  thickness: 4,
                ),

                // Grafik HLS dan RLS
                SizedBox(
                  height: screenHeight * 0.45,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Harapan Lama Sekolah (HLS) dan Rata-Rata Lama Sekolah (RLS)\n'
                          'Kabupaten Cilacap $tahun1-$tahun5 (tahun)',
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
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 20,
                      interval: 2,
                    ),
                    tooltipBehavior: tooltip2,
                    series: <CartesianSeries>[
                      ColumnSeries<_ChartData2, String>(
                        dataSource: data2,
                        xValueMapper: (_ChartData2 data2, _) => data2.x,
                        yValueMapper: (_ChartData2 data2, _) => data2.y,
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        name: 'HLS',
                        color: const Color.fromARGB(255, 15, 197, 8),
                      ),
                      ColumnSeries<_ChartData2, String>(
                        dataSource: data2,
                        xValueMapper: (_ChartData2 data2, _) => data2.x,
                        yValueMapper: (_ChartData2 data2, _) => data2.y1,
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        name: 'RLS',
                        color: const Color.fromARGB(255, 238, 162, 22),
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
                const Divider(
                  color: Color.fromARGB(255, 233, 215, 215),
                  height: 10,
                  thickness: 4,
                ),

                // Grafik PPP
                SizedBox(
                  height: screenHeight * 0.40,
                  width: screenWidth,
                  child: SfCartesianChart(
                    title: ChartTitle(
                      text:
                          'Pengeluaran Riil Kabupaten Cilacap per Kapita\n'
                          'per Tahun yang Disuaikan (ribu rupiah) $tahun1-$tahun5',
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
                      isVisible: false,
                      position: LegendPosition.bottom,
                    ),
                    primaryYAxis: NumericAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      minimum: 0,
                      maximum: 20,
                      interval: 5,
                    ),
                    tooltipBehavior: tooltip3,
                    series: <CartesianSeries>[
                      LineSeries<_ChartData3, String>(
                        dataSource: data3,
                        xValueMapper: (_ChartData3 data3, _) => data3.x,
                        yValueMapper: (_ChartData3 data3, _) => data3.y,
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          shape: DataMarkerType.diamond,
                        ),
                        dataLabelSettings: const DataLabelSettings(
                          isVisible: true,
                          textStyle: TextStyle(fontSize: 10),
                        ),
                        width: 3,
                        name: 'Pengeluaran per Kapita',
                        color: const Color.fromARGB(255, 192, 34, 6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChartData {
  _ChartData(this.x, this.y);
  final String x;
  final double? y;
}

class _ChartData1 {
  _ChartData1(this.x, this.y);
  final String x;
  final double? y;
}

class _ChartData2 {
  _ChartData2(this.x, this.y, this.y1);
  final String x;
  final double? y;
  final double? y1;
}

class _ChartData3 {
  _ChartData3(this.x, this.y);
  final String x;
  final double? y;
}
