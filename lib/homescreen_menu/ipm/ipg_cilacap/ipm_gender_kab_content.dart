// ignore_for_file: library_private_types_in_public_api, prefer_interpolation_to_compose_strings, camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/ipm/ipg_cilacap/body_grafik_ipm_gender.dart';
import 'package:bps_cilacap/restAPI/repository_ipm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _IpgRow {
  final String rincian;
  final double v1;
  final double v2;
  final double v3;
  final double v4;
  final double v5;
  final int decimals;
  final int maxLines;
  final bool isSectionHeader;
  final bool isSummary;
  final bool isFooter;
  final bool indent;

  const _IpgRow({
    required this.rincian,
    required this.v1,
    required this.v2,
    required this.v3,
    required this.v4,
    required this.v5,
    this.decimals = 2,
    this.maxLines = 1,
    this.isSectionHeader = false,
    this.isSummary = false,
    this.isFooter = false,
    this.indent = false,
  });
}

class IpmGenderKabContent extends StatefulWidget {
  const IpmGenderKabContent({Key? key}) : super(key: key);

  @override
  _IpmGenderKabContentState createState() => _IpmGenderKabContentState();
}

class _IpmGenderKabContentState extends State<IpmGenderKabContent> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  final RepositoryIpm repositoryipm = RepositoryIpm();
  late final Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryipm.getData();
  }

  double _parseDouble(dynamic raw) {
    final cleaned = (raw ?? '0').toString().replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  bool _isPengeluaranRow(String label) {
    final normalized = label.toLowerCase().replaceAll('"', '').trim();
    return normalized.contains('pengeluaran per kapita') ||
        normalized.contains('ppp');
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
        return _forceDecimalsInXlsx(bytes);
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

  Uint8List _forceDecimalsInXlsx(Uint8List bytes) {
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

  Color _rowTextColor(_IpgRow row) {
    if (row.isFooter) return _bluePrimary;
    if (row.isSectionHeader) return _bluePrimary;
    return const Color(0xFF0F172A);
  }

  EdgeInsets _cellPadding(_IpgRow row, {bool isLabel = false}) {
    final vertical = row.isFooter
        ? 3.0
        : row.isSectionHeader
        ? 2.5
        : row.isSummary
        ? 2.0
        : 1.0;
    if (isLabel) {
      return EdgeInsets.only(
        left: row.indent ? 12 : 6,
        right: 6,
        top: vertical,
        bottom: vertical,
      );
    }
    return EdgeInsets.symmetric(horizontal: 5, vertical: vertical);
  }

  double _calcRincianColumnWidth(
    BuildContext context,
    List<_IpgRow> rows,
    double screenWidth,
  ) {
    final textScaler = MediaQuery.textScalerOf(context);
    double maxTextWidth = 0;

    for (final row in rows) {
      final style = TextStyle(
        fontSize: (row.isSectionHeader || row.isSummary || row.isFooter)
            ? 12.0
            : 11.5,
        fontWeight: (row.isSectionHeader || row.isSummary || row.isFooter)
            ? FontWeight.bold
            : FontWeight.normal,
      );
      for (final line in row.rincian.split('\n')) {
        final painter = TextPainter(
          text: TextSpan(text: line, style: style),
          maxLines: 1,
          textScaler: textScaler,
          textDirection: Directionality.of(context),
        )..layout();

        final indent = row.indent ? 12.0 : 6.0;
        final total = painter.width + indent + 12.0;
        if (total > maxTextWidth) {
          maxTextWidth = total;
        }
      }
    }

    return maxTextWidth.clamp(150.0, (screenWidth * 0.56).clamp(185.0, 235.0));
  }

  AdaptiveTableColumn<_IpgRow> _numCol(
    String id,
    String title,
    double width,
    double Function(_IpgRow) getter,
  ) {
    return AdaptiveTableColumn<_IpgRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _centeredHeader(title, singleLine: true),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, 2),
      cellBuilder: (_, row) => Padding(
        padding: _cellPadding(row),
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(
            Format.convertTo(getter(row), row.decimals),
            textAlign: TextAlign.right,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: (row.isSectionHeader || row.isSummary || row.isFooter)
                  ? 12.0
                  : 11.5,
              height: 1.05,
              fontWeight: (row.isSectionHeader || row.isSummary || row.isFooter)
                  ? FontWeight.bold
                  : FontWeight.normal,
              color: _rowTextColor(row),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth =
        MediaQuery.of(context).size.width -
        MediaQuery.of(context).padding.left -
        MediaQuery.of(context).padding.right;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black87,
        title: const Text(
          '[IPG] Indeks Pembangunan Gender',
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
          if (isiipm.length <= 14) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final String tahun1 = (isiipm[0].tahun ?? '').toString();
          final String tahun2 = (isiipm[1].tahun ?? '').toString();
          final String tahun3 = (isiipm[2].tahun ?? '').toString();
          final String tahun4 = (isiipm[3].tahun ?? '').toString();
          final String tahun5 = (isiipm[4].tahun ?? '').toString();

          final double uhh1 = _parseDouble(isiipm[0].uhh_lfsp2020);
          final double uhh2 = _parseDouble(isiipm[1].uhh_lfsp2020);
          final double uhh3 = _parseDouble(isiipm[2].uhh_lfsp2020);
          final double uhh4 = _parseDouble(isiipm[3].uhh_lfsp2020);
          final double uhh5 = _parseDouble(isiipm[4].uhh_lfsp2020);

          final double rls1 = _parseDouble(isiipm[0].rls);
          final double rls2 = _parseDouble(isiipm[1].rls);
          final double rls3 = _parseDouble(isiipm[2].rls);
          final double rls4 = _parseDouble(isiipm[3].rls);
          final double rls5 = _parseDouble(isiipm[4].rls);

          final double hls1 = _parseDouble(isiipm[0].hls);
          final double hls2 = _parseDouble(isiipm[1].hls);
          final double hls3 = _parseDouble(isiipm[2].hls);
          final double hls4 = _parseDouble(isiipm[3].hls);
          final double hls5 = _parseDouble(isiipm[4].hls);

          final double ppp1 = _parseDouble(isiipm[0].ppp);
          final double ppp2 = _parseDouble(isiipm[1].ppp);
          final double ppp3 = _parseDouble(isiipm[2].ppp);
          final double ppp4 = _parseDouble(isiipm[3].ppp);
          final double ppp5 = _parseDouble(isiipm[4].ppp);

          final double ipmlf1 = _parseDouble(isiipm[0].ipm_lfsp2020);
          final double ipmlf2 = _parseDouble(isiipm[1].ipm_lfsp2020);
          final double ipmlf3 = _parseDouble(isiipm[2].ipm_lfsp2020);
          final double ipmlf4 = _parseDouble(isiipm[3].ipm_lfsp2020);
          final double ipmlf5 = _parseDouble(isiipm[4].ipm_lfsp2020);

          final double uhh_lk1 = _parseDouble(isiipm[5].uhh_lfsp2020);
          final double uhh_lk2 = _parseDouble(isiipm[6].uhh_lfsp2020);
          final double uhh_lk3 = _parseDouble(isiipm[7].uhh_lfsp2020);
          final double uhh_lk4 = _parseDouble(isiipm[8].uhh_lfsp2020);
          final double uhh_lk5 = _parseDouble(isiipm[9].uhh_lfsp2020);

          final double rls_lk1 = _parseDouble(isiipm[5].rls);
          final double rls_lk2 = _parseDouble(isiipm[6].rls);
          final double rls_lk3 = _parseDouble(isiipm[7].rls);
          final double rls_lk4 = _parseDouble(isiipm[8].rls);
          final double rls_lk5 = _parseDouble(isiipm[9].rls);

          final double hls_lk1 = _parseDouble(isiipm[5].hls);
          final double hls_lk2 = _parseDouble(isiipm[6].hls);
          final double hls_lk3 = _parseDouble(isiipm[7].hls);
          final double hls_lk4 = _parseDouble(isiipm[8].hls);
          final double hls_lk5 = _parseDouble(isiipm[9].hls);

          final double ppp_lk1 = _parseDouble(isiipm[5].ppp);
          final double ppp_lk2 = _parseDouble(isiipm[6].ppp);
          final double ppp_lk3 = _parseDouble(isiipm[7].ppp);
          final double ppp_lk4 = _parseDouble(isiipm[8].ppp);
          final double ppp_lk5 = _parseDouble(isiipm[9].ppp);

          final double ipmlf_lk1 = _parseDouble(isiipm[5].ipm_lfsp2020);
          final double ipmlf_lk2 = _parseDouble(isiipm[6].ipm_lfsp2020);
          final double ipmlf_lk3 = _parseDouble(isiipm[7].ipm_lfsp2020);
          final double ipmlf_lk4 = _parseDouble(isiipm[8].ipm_lfsp2020);
          final double ipmlf_lk5 = _parseDouble(isiipm[9].ipm_lfsp2020);

          final double uhh_pr1 = _parseDouble(isiipm[10].uhh_lfsp2020);
          final double uhh_pr2 = _parseDouble(isiipm[11].uhh_lfsp2020);
          final double uhh_pr3 = _parseDouble(isiipm[12].uhh_lfsp2020);
          final double uhh_pr4 = _parseDouble(isiipm[13].uhh_lfsp2020);
          final double uhh_pr5 = _parseDouble(isiipm[14].uhh_lfsp2020);

          final double rls_pr1 = _parseDouble(isiipm[10].rls);
          final double rls_pr2 = _parseDouble(isiipm[11].rls);
          final double rls_pr3 = _parseDouble(isiipm[12].rls);
          final double rls_pr4 = _parseDouble(isiipm[13].rls);
          final double rls_pr5 = _parseDouble(isiipm[14].rls);

          final double hls_pr1 = _parseDouble(isiipm[10].hls);
          final double hls_pr2 = _parseDouble(isiipm[11].hls);
          final double hls_pr3 = _parseDouble(isiipm[12].hls);
          final double hls_pr4 = _parseDouble(isiipm[13].hls);
          final double hls_pr5 = _parseDouble(isiipm[14].hls);

          final double ppp_pr1 = _parseDouble(isiipm[10].ppp);
          final double ppp_pr2 = _parseDouble(isiipm[11].ppp);
          final double ppp_pr3 = _parseDouble(isiipm[12].ppp);
          final double ppp_pr4 = _parseDouble(isiipm[13].ppp);
          final double ppp_pr5 = _parseDouble(isiipm[14].ppp);

          final double ipmlf_pr1 = _parseDouble(isiipm[10].ipm_lfsp2020);
          final double ipmlf_pr2 = _parseDouble(isiipm[11].ipm_lfsp2020);
          final double ipmlf_pr3 = _parseDouble(isiipm[12].ipm_lfsp2020);
          final double ipmlf_pr4 = _parseDouble(isiipm[13].ipm_lfsp2020);
          final double ipmlf_pr5 = _parseDouble(isiipm[14].ipm_lfsp2020);

          final double ipgN1 = _parseDouble(isiipm[0].ipg);
          final double ipgN2 = _parseDouble(isiipm[1].ipg);
          final double ipgN3 = _parseDouble(isiipm[2].ipg);
          final double ipgN4 = _parseDouble(isiipm[3].ipg);
          final double ipgN5 = _parseDouble(isiipm[4].ipg);

          final List<_IpgRow> tableRows = [
            _IpgRow(
              rincian: 'UHH (tahun)',
              v1: uhh1,
              v2: uhh2,
              v3: uhh3,
              v4: uhh4,
              v5: uhh5,
              isSectionHeader: true,
            ),
            _IpgRow(
              rincian: 'UHH Laki-laki',
              v1: uhh_lk1,
              v2: uhh_lk2,
              v3: uhh_lk3,
              v4: uhh_lk4,
              v5: uhh_lk5,
              indent: true,
            ),
            _IpgRow(
              rincian: 'UHH Perempuan',
              v1: uhh_pr1,
              v2: uhh_pr2,
              v3: uhh_pr3,
              v4: uhh_pr4,
              v5: uhh_pr5,
              indent: true,
            ),
            _IpgRow(
              rincian: 'RLS (tahun)',
              v1: rls1,
              v2: rls2,
              v3: rls3,
              v4: rls4,
              v5: rls5,
              isSectionHeader: true,
            ),
            _IpgRow(
              rincian: 'RLS Laki-laki',
              v1: rls_lk1,
              v2: rls_lk2,
              v3: rls_lk3,
              v4: rls_lk4,
              v5: rls_lk5,
              indent: true,
            ),
            _IpgRow(
              rincian: 'RLS Perempuan',
              v1: rls_pr1,
              v2: rls_pr2,
              v3: rls_pr3,
              v4: rls_pr4,
              v5: rls_pr5,
              indent: true,
            ),
            _IpgRow(
              rincian: 'HLS (tahun)',
              v1: hls1,
              v2: hls2,
              v3: hls3,
              v4: hls4,
              v5: hls5,
              isSectionHeader: true,
            ),
            _IpgRow(
              rincian: 'HLS Laki-laki',
              v1: hls_lk1,
              v2: hls_lk2,
              v3: hls_lk3,
              v4: hls_lk4,
              v5: hls_lk5,
              indent: true,
            ),
            _IpgRow(
              rincian: 'HLS Perempuan',
              v1: hls_pr1,
              v2: hls_pr2,
              v3: hls_pr3,
              v4: hls_pr4,
              v5: hls_pr5,
              indent: true,
            ),
            _IpgRow(
              rincian: 'PPP (juta Rp)',
              v1: ppp1,
              v2: ppp2,
              v3: ppp3,
              v4: ppp4,
              v5: ppp5,
              decimals: 3,
              maxLines: 2,
              isSectionHeader: true,
            ),
            _IpgRow(
              rincian: 'PPP Laki-laki',
              v1: ppp_lk1,
              v2: ppp_lk2,
              v3: ppp_lk3,
              v4: ppp_lk4,
              v5: ppp_lk5,
              decimals: 3,
              indent: true,
            ),
            _IpgRow(
              rincian: 'PPP Perempuan',
              v1: ppp_pr1,
              v2: ppp_pr2,
              v3: ppp_pr3,
              v4: ppp_pr4,
              v5: ppp_pr5,
              decimals: 3,
              indent: true,
            ),
            _IpgRow(
              rincian: 'IPM',
              v1: ipmlf1,
              v2: ipmlf2,
              v3: ipmlf3,
              v4: ipmlf4,
              v5: ipmlf5,
              isSummary: true,
            ),
            _IpgRow(
              rincian: 'IPM Laki-laki',
              v1: ipmlf_lk1,
              v2: ipmlf_lk2,
              v3: ipmlf_lk3,
              v4: ipmlf_lk4,
              v5: ipmlf_lk5,
              isSummary: true,
            ),
            _IpgRow(
              rincian: 'IPM Perempuan',
              v1: ipmlf_pr1,
              v2: ipmlf_pr2,
              v3: ipmlf_pr3,
              v4: ipmlf_pr4,
              v5: ipmlf_pr5,
              isSummary: true,
            ),
            _IpgRow(
              rincian: 'IPG',
              v1: ipgN1,
              v2: ipgN2,
              v3: ipgN3,
              v4: ipgN4,
              v5: ipgN5,
              isFooter: true,
            ),
          ];

          final String exportFileName = tahun1.isNotEmpty && tahun5.isNotEmpty
              ? 'ipg_kab_cilacap_${tahun1}_$tahun5'
              : 'ipg_kab_cilacap';

          final double colYearWidth = (screenWidth * 0.24).clamp(76.0, 112.0);
          final double rincianColWidth = _calcRincianColumnWidth(
            scaffoldContext,
            tableRows,
            screenWidth,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: Text(
                    '[IPG] Indeks Pembangunan Manusia (IPM) dan Komponennya '
                    'Menurut Jenis Kelamin dan IPG\n'
                    'Kabupaten Cilacap Tahun $tahun1-$tahun5',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(
                  height: 520,
                  width: screenWidth,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(
                      menuPadding: EdgeInsets.zero,
                    ),
                    child: AdaptiveTableLayout<_IpgRow>(
                      key: ValueKey('ipg_table_${tahun1}_$tahun5'),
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
                              fontSize: 14.0,
                              color: Colors.white,
                            ),
                            rowBackgroundColor: Colors.transparent,
                            alternateRowBackgroundColor: Colors.transparent,
                            useAlternateRows: false,
                          ),
                      columns: [
                        AdaptiveTableColumn<_IpgRow>(
                          id: 'rincian',
                          title: 'IPM & Komponennya',
                          width: rincianColWidth,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (_) =>
                              _centeredHeader('IPM &\nKomponennya'),
                          cellBuilder: (_, row) => Padding(
                            padding: _cellPadding(row, isLabel: true),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                row.rincian,
                                maxLines: row.maxLines,
                                softWrap: row.maxLines > 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize:
                                      (row.isSectionHeader ||
                                          row.isSummary ||
                                          row.isFooter)
                                      ? 12.0
                                      : 11.5,
                                  height: 1.05,
                                  fontWeight:
                                      (row.isSectionHeader ||
                                          row.isSummary ||
                                          row.isFooter)
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: _rowTextColor(row),
                                ),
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
                    'Catatan:\n'
                    '- UHH dihitung menggunakan data LFSP2020.',
                    style: TextStyle(fontSize: 11, color: Colors.black),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            CustomPageRoute(
              child: const BodyGrafikIpmGender(),
              direction: AxisDirection.left,
            ),
          );
        },
        child: const Icon(Icons.bar_chart_sharp),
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
