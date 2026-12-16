// ignore_for_file: camel_case_types

import 'dart:io';
import 'dart:typed_data';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_penduduk_kecamatan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class Data {
  final int index;
  final String kecamatan;
  final String lk;
  final String pr;
  final bool isTotal;

  const Data({
    required this.index,
    required this.kecamatan,
    required this.lk,
    required this.pr,
    this.isTotal = false,
  });
}

class PendudukRegKecamatanE extends StatefulWidget {
  const PendudukRegKecamatanE({super.key});

  @override
  State<PendudukRegKecamatanE> createState() => _PendudukRegKecamatanEState();
}

class _PendudukRegKecamatanEState extends State<PendudukRegKecamatanE> {
  final RepositoryJumlahPendudukKecamatan _jumlahPendudukKecamatan =
      RepositoryJumlahPendudukKecamatan();
  late final Future<dynamic> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _jumlahPendudukKecamatan.getData();
  }

  // Parse as int so Excel keeps raw numeric cells without ".00" decimals
  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.round();
    final cleaned = value.toString().replaceAll(',', '').trim();
    return int.tryParse(cleaned) ?? double.tryParse(cleaned)?.round() ?? 0;
  }

  // Format angka dengan pemisah ribuan untuk layar aplikasi, Word, dan PDF
  String _formatRibuan(Object? v) {
    if (v == null) return '0';
    if (v is num) return Format.convertTo(v.toDouble(), 0);
    final parsed = double.tryParse(v.toString());
    return parsed != null ? Format.convertTo(parsed, 0) : v.toString();
  }

  /// Bold only for exact "Kab. Cilacap" (excludes Cilacap Selatan, Tengah, Utara).
  bool _isCilacapBoldRow(Data data) {
    return data.kecamatan.trim().toLowerCase() == 'kab. cilacap';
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

  List<Data> _mapItems(List rawList) {
    final List<Data> items = [];

    // Rows 1..24 (indices 0..23)
    final int count = rawList.length >= 24 ? 24 : rawList.length;
    for (int i = 0; i < count; i++) {
      final item = rawList[i];
      items.add(
        Data(
          index: i,
          kecamatan: '${item.kecamatan}',
          lk: item.lkreg.toString(),
          pr: item.prreg.toString(),
        ),
      );
    }

    // Row 25 (index 24) as total row
    if (rawList.length >= 25) {
      final totalItem = rawList[24];
      items.add(
        Data(
          index: 24,
          kecamatan: ' ${totalItem.kecamatan}',
          lk: totalItem.lkreg.toString(),
          pr: totalItem.prreg.toString(),
          isTotal: true,
        ),
      );
    }

    return items;
  }

  String _extractTahunExport(List rawList) {
    if (rawList.isEmpty) return '';
    try {
      final dynamic firstItem = rawList.first;
      final String rawTahun123 = firstItem.tahun?.toString().trim() ?? '';
      if (rawTahun123.length >= 4) {
        return rawTahun123.substring(0, 4);
      }
      final String rawTahun = firstItem.tahun?.toString().trim() ?? '';
      return rawTahun.length >= 4 ? rawTahun.substring(0, 4) : rawTahun;
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder(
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

          final List rawList = snapshot.hasData ? (snapshot.data as List) : [];
          final List<Data> items = _mapItems(rawList);
          final String tahunExport = _extractTahunExport(rawList);

          return Column(
            children: [
              Expanded(
                child: AdaptiveTableLayout<Data>(
                  items: items,
                  isLoading:
                      snapshot.connectionState == ConnectionState.waiting,
                  // Memaksa tampilan tetap berbentuk tabel grid di layar HP
                  layoutMode: TableLayoutMode.table,
                  fillHeight: true,
                  showPagination: false,
                  showSelection: false,
                  showSearch: false,
                  density: TableDensity.compact,
                  theme:
                      AdaptiveTableTheme.light(
                        scaffoldContext,
                        accentColor: const Color(0xFF0D47A1), // Dark Blue
                      ).copyWith(
                        headerBackgroundColor: const Color(
                          0xFF0D47A1,
                        ), // Dark Blue
                        headerTextStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                        rowBackgroundColor: const Color(
                          0xFFF5FAFF,
                        ), // Very Light Blue (odd rows)
                        alternateRowBackgroundColor: const Color(
                          0xFFE3F2FD,
                        ), // Very Light Blue (even rows)
                        useAlternateRows: true,
                      ),
                  columns: [
                    AdaptiveTableColumn<Data>(
                      id: 'wilayah',
                      title: 'Kecamatan',
                      width: screenWidth * 0.37,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment
                          .start, // Left align di PDF/Word/Excel
                      headerBuilder: (context) => _centeredHeader('Kecamatan'),
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            data.kecamatan,
                            style: TextStyle(
                              fontWeight: isBold
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 13,
                              color: const Color.fromARGB(255, 17, 17, 17),
                            ),
                          ),
                        );
                      },
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'lkreg',
                      title: 'Lk',
                      width: screenWidth * 0.26,
                      alignment: TableColumnAlignment
                          .end, // Right align di PDF/Word/Excel
                      headerBuilder: (context) =>
                          _centeredHeader('Lk', leftPadding: 25),
                      valueFormatter: _formatRibuan,
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        final val = _parseInt(data.lk);
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            _formatRibuan(val),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: isBold
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 12.5,
                              color: const Color.fromARGB(255, 17, 17, 17),
                            ),
                          ),
                        );
                      },
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'prreg',
                      title: 'Pr',
                      width: screenWidth * 0.26,
                      alignment: TableColumnAlignment
                          .end, // Right align di PDF/Word/Excel
                      headerBuilder: (context) =>
                          _centeredHeader('Pr', leftPadding: 25),
                      valueFormatter: _formatRibuan,
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        final val = _parseInt(data.pr);
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            _formatRibuan(val),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: isBold
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 12.5,
                              color: const Color.fromARGB(255, 17, 17, 17),
                            ),
                          ),
                        );
                      },
                    ),
                    AdaptiveTableColumn<Data>(
                      id: 'lkreg_prreg',
                      title: 'Lk+Pr',
                      width: screenWidth * 0.30,
                      alignment: TableColumnAlignment
                          .end, // Right align di PDF/Word/Excel
                      headerBuilder: (context) =>
                          _centeredHeader('Lk+Pr', leftPadding: 18),
                      valueFormatter: _formatRibuan,
                      cellBuilder: (context, data) {
                        final isBold = _isCilacapBoldRow(data);
                        final totalVal =
                            _parseInt(data.lk) + _parseInt(data.pr);
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            _formatRibuan(totalVal),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: isBold
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 12.5,
                              color: const Color.fromARGB(255, 17, 17, 17),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  // Key cocok dengan column id, dan tipe int menjaga format Number di Excel
                  valueProviders: {
                    'wilayah': (d) => d.kecamatan,
                    'lkreg': (d) => _parseInt(d.lk),
                    'prreg': (d) => _parseInt(d.pr),
                    'lkreg_prreg': (d) => _parseInt(d.lk) + _parseInt(d.pr),
                  },
                  // Pengaturan Ekspor: Simpan ke HP atau Kirim ke Drive/Email
                  showExport: true,
                  showPrint: false,
                  exportOptions: TableExportOptions(
                    fileName: tahunExport.isNotEmpty
                        ? 'penduduk_registrasi_bykecamatan_$tahunExport'
                        : 'penduduk_registrasi_bykecamatan',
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
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(top: 4, left: 4, bottom: 10),
                child: const Text(
                  ' Sumber Data : Hasil Registrasi (Dinas Kependudukan dan Pencatatan Sipil Kabupaten Cilacap)',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.normal),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
