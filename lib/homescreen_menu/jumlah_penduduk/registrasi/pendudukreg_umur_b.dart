// ignore_for_file: camel_case_types, prefer_interpolation_to_compose_strings

import 'dart:io';
import 'dart:typed_data';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_penduduk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class AgeGroupRow {
  final String id;
  final String kelompokUmur;
  final int lakiLaki;
  final int perempuan;
  final bool isTotal;

  const AgeGroupRow({
    required this.id,
    required this.kelompokUmur,
    required this.lakiLaki,
    required this.perempuan,
    this.isTotal = false,
  });

  int get jumlah => lakiLaki + perempuan;
}

class PendudukRegUmurB extends StatefulWidget {
  const PendudukRegUmurB({super.key});

  @override
  State<PendudukRegUmurB> createState() => _PendudukRegUmurBState();
}

class _PendudukRegUmurBState extends State<PendudukRegUmurB> {
  final RepositoryJumlahPenduduk _repositoryJumlahPenduduk =
      RepositoryJumlahPenduduk();
  late Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _repositoryJumlahPenduduk.getData();
  }

  int _parseCount(dynamic value) {
    return int.tryParse(value.toString().replaceAll(',', '').trim()) ?? 0;
  }

  String _extractTahunExport(List<dynamic> rawList) {
    if (rawList.length <= 15) return '';
    try {
      final String rawTahun = rawList[15].tahun?.toString().trim() ?? '';
      return rawTahun.length >= 4 ? rawTahun.substring(0, 4) : rawTahun;
    } catch (_) {
      return '';
    }
  }

  /// Menampilkan pilihan tujuan ekspor: Simpan ke HP atau Bagikan (Drive, Email, WA, dll.)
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
                      color: Color(0xFF0D47A1),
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
                    child: Icon(Icons.share_rounded, color: Color(0xFF0D47A1)),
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

  /// Opsi 1: Simpan langsung ke Internal Storage HP
  Future<void> _saveToInternalStorage(
    BuildContext context,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      Directory? targetDir;

      if (Platform.isAndroid) {
        var status = await Permission.storage.status;
        if (!status.isGranted) {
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
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File tersimpan di:\n$filePath'),
          backgroundColor: const Color(0xFF0D47A1),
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

  /// Opsi 2: Buka Share Sheet sistem (Google Drive, Gmail/Email, WhatsApp, dll.)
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

  List<AgeGroupRow> _buildAgeGroupRows(List<dynamic> items) {
    final lkItem = items[14];
    final prItem = items[15];

    final List<({String label, dynamic lkRaw, dynamic prRaw})> brackets = [
      (label: '0 - 4', lkRaw: lkItem.a, prRaw: prItem.a),
      (label: '5 - 9', lkRaw: lkItem.b, prRaw: prItem.b),
      (label: '10 - 14', lkRaw: lkItem.c, prRaw: prItem.c),
      (label: '15 - 19', lkRaw: lkItem.d, prRaw: prItem.d),
      (label: '20 - 24', lkRaw: lkItem.e, prRaw: prItem.e),
      (label: '25 - 29', lkRaw: lkItem.f, prRaw: prItem.f),
      (label: '30 - 34', lkRaw: lkItem.g, prRaw: prItem.g),
      (label: '35 - 39', lkRaw: lkItem.h, prRaw: prItem.h),
      (label: '40 - 44', lkRaw: lkItem.i, prRaw: prItem.i),
      (label: '45 - 49', lkRaw: lkItem.j, prRaw: prItem.j),
      (label: '50 - 54', lkRaw: lkItem.k, prRaw: prItem.k),
      (label: '55 - 59', lkRaw: lkItem.l, prRaw: prItem.l),
      (label: '60 - 64', lkRaw: lkItem.m, prRaw: prItem.m),
      (label: '65 - 69', lkRaw: lkItem.n, prRaw: prItem.n),
      (label: '70 - 74', lkRaw: lkItem.o, prRaw: prItem.o),
      (label: '75 +', lkRaw: lkItem.p, prRaw: prItem.p),
    ];

    int sumLk = 0;
    int sumPr = 0;

    final rows = <AgeGroupRow>[];
    for (int i = 0; i < brackets.length; i++) {
      final b = brackets[i];
      final lk = _parseCount(b.lkRaw);
      final pr = _parseCount(b.prRaw);
      sumLk += lk;
      sumPr += pr;

      rows.add(
        AgeGroupRow(
          id: 'age_$i',
          kelompokUmur: b.label,
          lakiLaki: lk,
          perempuan: pr,
        ),
      );
    }

    rows.add(
      AgeGroupRow(
        id: 'age_total',
        kelompokUmur: 'Jumlah',
        lakiLaki: sumLk,
        perempuan: sumPr,
        isTotal: true,
      ),
    );

    return rows;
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

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<dynamic>(
          future: _futureData,
          builder: (scaffoldContext, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Database Error'));
            }

            final bool isWaiting =
                snapshot.connectionState == ConnectionState.waiting ||
                !snapshot.hasData;
            final List<dynamic> isipendudukumur =
                (snapshot.data as List<dynamic>?) ?? [];

            if (!isWaiting && isipendudukumur.length <= 19) {
              return const Center(
                child: Text('Data kelompok umur tidak lengkap'),
              );
            }

            final List<AgeGroupRow> rows = isWaiting
                ? []
                : _buildAgeGroupRows(isipendudukumur);
            final String tahunExport = _extractTahunExport(isipendudukumur);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AdaptiveTableLayout<AgeGroupRow>(
                    items: rows,
                    isLoading: isWaiting,
                    layoutMode: TableLayoutMode.table,
                    fillHeight: true,
                    showPagination: false,
                    showSelection: false,
                    showSearch: false,
                    showExport: true,
                    showPrint: false,
                    density: TableDensity.compact,
                    rowKey: (row) => row.id,
                    theme:
                        AdaptiveTableTheme.light(
                          scaffoldContext,
                          accentColor: const Color(0xFF0D47A1),
                        ).copyWith(
                          headerBackgroundColor: const Color(0xFF0D47A1),
                          headerTextStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                          rowBackgroundColor: const Color(0xFFF5FAFF),
                          alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                          useAlternateRows: true,
                        ),
                    columns: [
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'kelompok_umur',
                        title: 'Kelompok Umur',
                        width: screenWidth * 0.35,
                        pin: ColumnPin.start,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Kelompok Umur', leftPadding: 10),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.center,
                            child: Text(
                              row.kelompokUmur,
                              style: TextStyle(
                                fontWeight: row.isTotal
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12.5,
                                color: const Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          );
                        },
                      ),
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'laki_laki',
                        title: 'Lk',
                        width: screenWidth * 0.25,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Lk', leftPadding: 15),
                        valueFormatter: (v) => Format.convertTo(v as int?, 0),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              Format.convertTo(row.lakiLaki, 0),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontWeight: row.isTotal
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12.0,
                                color: const Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          );
                        },
                      ),
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'perempuan',
                        title: 'Pr',
                        width: screenWidth * 0.25,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Pr', leftPadding: 15),
                        valueFormatter: (v) => Format.convertTo(v as int?, 0),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              Format.convertTo(row.perempuan, 0),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontWeight: row.isTotal
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12.0,
                                color: const Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          );
                        },
                      ),
                      AdaptiveTableColumn<AgeGroupRow>(
                        id: 'jumlah',
                        title: 'Lk+Pr',
                        width: screenWidth * 0.28,
                        alignment: TableColumnAlignment.center,
                        headerBuilder: (context) =>
                            _centeredHeader('Lk+Pr', leftPadding: 10),
                        valueFormatter: (v) => Format.convertTo(v as int?, 0),
                        cellBuilder: (context, row) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              Format.convertTo(row.jumlah, 0),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontWeight: row.isTotal
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12.0,
                                color: const Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    valueProviders: {
                      'kelompok_umur': (r) => r.kelompokUmur,
                      'laki_laki': (r) => r.lakiLaki,
                      'perempuan': (r) => r.perempuan,
                      'jumlah': (r) => r.jumlah,
                    },
                    exportOptions: TableExportOptions(
                      fileName: tahunExport.isNotEmpty
                          ? 'penduduk_by_umurjk_$tahunExport'
                          : 'penduduk_by_umurjk',
                      includeTotals: false,
                      onExport: (format, bytes, fileName) async {
                        await _showExportDestinationSheet(
                          scaffoldContext,
                          bytes,
                          fileName,
                        );
                      },
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  color: Colors.white,
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sumber Data : Hasil Registrasi Penduduk (Dinas Kependudukan dan Pencatatan Sipil Kabupaten Cilacap)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}