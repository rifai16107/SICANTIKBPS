import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const MaterialApp(home: NakerkabkotLapusC()));

class NakerkabkotLapusC extends StatefulWidget {
  const NakerkabkotLapusC({super.key});

  @override
  State<NakerkabkotLapusC> createState() => _NakerkabkotLapusCState();
}

class _NakerkabkotLapusCState extends State<NakerkabkotLapusC> {
  late final Future<List<Data>> _futureData = fetchData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 140.0;
  static const double _numColWidth = 105.0;
  static const double _jumlahColWidth = 115.0;
  static const double _regularRowHeight = 15.0;
  static const double _headerHeight = 45.0;
  static const double _tableSidePadding = 2.0; // 1px left + 1px right = ~2px

  double _num(String? v) {
    if (v == null) return 0.0;
    return double.tryParse(v.replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => Format.convertTo((v ?? 0.0).round(), 0);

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

  String _extractYear(List<Data> items) {
    if (items.isEmpty) return '';
    final raw = items.first.tahun.trim();
    if (raw.length >= 14) return raw.substring(10, 14);
    return raw;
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

  Widget _headerCell(
    String title, {
    bool isNumeric = false,
    double fontSize = 12.5,
  }) {
    return SizedBox(
      height: _headerHeight,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 3,
              softWrap: false,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: fontSize,
                height: 1.15,
                color: Colors.white,
              ),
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

  AdaptiveTableColumn<Data> _numCol(
    String id,
    String title,
    double width,
    double Function(Data) getter, {
    String? headerTitle,
    double headerFontSize = 12.5,
  }) {
    return AdaptiveTableColumn<Data>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.end,
      headerBuilder: (_) => _headerCell(
        headerTitle ?? title,
        isNumeric: true,
        fontSize: headerFontSize,
      ),
      valueFormatter: (v) => _fmt(v as double?),
      cellBuilder: (_, row) => _dataCell(
        _fmt(getter(row)),
        isNumeric: true,
        isBold: row.wilayah.toLowerCase().contains('jawa tengah'),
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
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _extractYear(items);
          final fileName = year.isNotEmpty
              ? 'naker_kabkot_lapus_$year'
              : 'naker_kabkot_lapus';

          final double tableHeight = (screenHeight * 0.62).clamp(380.0, 560.0);

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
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
                      child: AdaptiveTableLayout<Data>(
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
                          fileName: fileName,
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
                          AdaptiveTableColumn<Data>(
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
                          _numCol(
                            'lapus1_n3',
                            'Lap. Pekerjaan Utama A',
                            _numColWidth,
                            (d) => _num(d.lapus1_n3),
                            headerTitle: 'Lap.\nPekerjaan\nUtama A',
                            headerFontSize: 13.5,
                          ),
                          _numCol(
                            'lapus2_n3',
                            'Lap. Pekerjaan Utama B',
                            _numColWidth,
                            (d) => _num(d.lapus2_n3),
                            headerTitle: 'Lap.\nPekerjaan\nUtama B',
                            headerFontSize: 13.5,
                          ),
                          _numCol(
                            'lapus3_n3',
                            'Lap. Pekerjaan Utama C',
                            _numColWidth,
                            (d) => _num(d.lapus3_n3),
                            headerTitle: 'Lap.\nPekerjaan\nUtama C',
                            headerFontSize: 13.5,
                          ),
                          _numCol(
                            'jumlah',
                            'Jumlah',
                            _jumlahColWidth,
                            (d) =>
                                _num(d.lapus1_n3) +
                                _num(d.lapus2_n3) +
                                _num(d.lapus3_n3),
                          ),
                        ],
                        valueProviders: {
                          'wilayah': (d) => d.wilayah,
                          'lapus1_n3': (d) => _num(d.lapus1_n3).roundToDouble(),
                          'lapus2_n3': (d) => _num(d.lapus2_n3).roundToDouble(),
                          'lapus3_n3': (d) => _num(d.lapus3_n3).roundToDouble(),
                          'jumlah': (d) =>
                              (_num(d.lapus1_n3) +
                                      _num(d.lapus2_n3) +
                                      _num(d.lapus3_n3))
                                  .roundToDouble(),
                        },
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

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/nakerkabkot-lapus');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    var cokk = jsonDecode(response.body);
    return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
  } else {
    throw Exception('Unexpected error occured!');
  }
}

// ignore_for_file: non_constant_identifier_names
class Data {
  final int id;
  final String wilayah;
  final String lapus1_n3;
  final String lapus2_n3;
  final String lapus3_n3;
  final String tahun;

  Data({
    required this.id,
    required this.wilayah,
    required this.lapus1_n3,
    required this.lapus2_n3,
    required this.lapus3_n3,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      wilayah: json['wilayah'],
      lapus1_n3: json['lapus1_n3'],
      lapus2_n3: json['lapus2_n3'],
      lapus3_n3: json['lapus3_n3'],
      tahun: json['tahun'],
    );
  }
}

class CatatanWidget extends StatelessWidget {
  const CatatanWidget({super.key});
  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    return SizedBox(
      width: screenWidth,
      height: 0.40 * screenHeight,
      child: Column(
        children: [
          Column(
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
                        text: ' Survei Angkatan Kerja Nasional (Sakernas)',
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
                  "Keterangan:",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(1),
                alignment: Alignment.centerLeft,
                child: RichText(
                  textAlign: TextAlign.left,
                  text: const TextSpan(
                    text: 'Lap. Pekerjaan Utama A:',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    children: <TextSpan>[
                      TextSpan(
                        text: ' Pertanian, Kehutanan, Perikanan.',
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
                padding: const EdgeInsets.all(1),
                alignment: Alignment.centerLeft,
                child: RichText(
                  textAlign: TextAlign.left,
                  text: const TextSpan(
                    text: 'Lap. Pekerjaan Utama B:',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    children: <TextSpan>[
                      TextSpan(
                        text:
                            'Pertambangan dan Penggalian; Industri Pengolahan; Pengadaan Listrik dan Gas; Pengadaan Air; Pengelolaan Sampah, Limbah, dan Daur Ulang; Konstruksi.',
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
                padding: const EdgeInsets.all(1),
                alignment: Alignment.centerLeft,
                child: RichText(
                  textAlign: TextAlign.justify,
                  text: const TextSpan(
                    text: 'Lap. Pekerjaan Utama C:',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    children: <TextSpan>[
                      TextSpan(
                        text:
                            'Perdagangan Besar dan Eceran; Reparasi Mobil dan Sepeda Motor; Transportasi dan Pergudangan; Penyediaan Akomodasi dan Makan Minum; Informasi dan Komunikasi; Jasa Keuangan dan Asuransi; Real Estat; Jasa Perusahaan; Administrasi Pemerintahan, Pertahanan, dan Jaminan Sosial Wajib; Jasa Pendidikan; Jasa Kesehatan dan Kegiatan Sosial; Jasa Lainnya',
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
          ),
        ],
      ),
    );
  }
}