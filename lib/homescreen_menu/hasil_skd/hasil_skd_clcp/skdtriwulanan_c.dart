// ignore_for_file: camel_case_types, prefer_interpolation_to_compose_strings, prefer_const_literals_to_create_immutables

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/restAPI/repository_skd_triwulanan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _SkdTriwulananRow {
  final String uraian;
  final String trw1;
  final String trw2;
  final String trw3;
  final String trw4;

  const _SkdTriwulananRow({
    required this.uraian,
    required this.trw1,
    required this.trw2,
    required this.trw3,
    required this.trw4,
  });
}

class SkdTriwulananC extends StatefulWidget {
  const SkdTriwulananC({Key? key}) : super(key: key);

  @override
  State<SkdTriwulananC> createState() => _SkdTriwulananCState();
}

RepositorySkdTriwulanan repositorySkdTriwulanan = RepositorySkdTriwulanan();

class _SkdTriwulananCState extends State<SkdTriwulananC> {
  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _rowHeight = 25.0;

  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = repositorySkdTriwulanan.getData().then(
      (value) => value is List ? List<dynamic>.from(value) : <dynamic>[],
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

  String _extractYear1(dynamic item) {
    try {
      final rawTahun = (item.tahun ?? '').toString().trim();
      if (rawTahun.length >= 14) {
        return rawTahun.substring(10, 14);
      }
    } catch (_) {}
    return '';
  }

  AdaptiveTableColumn<_SkdTriwulananRow> _metricColumn({
    required String id,
    required String title,
    required double width,
    required String Function(_SkdTriwulananRow) getter,
  }) {
    return AdaptiveTableColumn<_SkdTriwulananRow>(
      id: id,
      title: title,
      width: width,
      alignment: TableColumnAlignment.center,
      cellBuilder: (_, row) => SizedBox(
        height: _rowHeight,
        child: Center(
          child: Text(
            getter(row),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w500,
              color: Color.fromRGBO(15, 121, 153, 1),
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
      body: FutureBuilder<List<dynamic>>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Database Error'));
          }

          final isiSkdTriwulanan = snapshot.data ?? const <dynamic>[];
          if (isiSkdTriwulanan.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final item = isiSkdTriwulanan[0];
          final String thn1 = _extractYear1(item);

          final String ipkpTrw1n3 = (item.trw1n3_ipkp ?? '').toString();
          final String ipakTrw1n3 = (item.trw1n3_ipak ?? '').toString();
          final String ipkpTrw2n3 = (item.trw2n3_ipkp ?? '').toString();
          final String ipakTrw2n3 = (item.trw2n3_ipak ?? '').toString();
          final String ipkpTrw3n3 = (item.trw3n3_ipkp ?? '').toString();
          final String ipakTrw3n3 = (item.trw3n3_ipak ?? '').toString();
          final String ipkpTrw4n3 = (item.trw4n3_ipkp ?? '').toString();
          final String ipakTrw4n3 = (item.trw4n3_ipak ?? '').toString();

          final List<_SkdTriwulananRow> tableRows = [
            _SkdTriwulananRow(
              uraian: 'IPKP',
              trw1: ipkpTrw1n3,
              trw2: ipkpTrw2n3,
              trw3: ipkpTrw3n3,
              trw4: ipkpTrw4n3,
            ),
            _SkdTriwulananRow(
              uraian: 'IPAK',
              trw1: ipakTrw1n3,
              trw2: ipakTrw2n3,
              trw3: ipakTrw3n3,
              trw4: ipakTrw4n3,
            ),
          ];

          final String exportFileName = thn1.isNotEmpty
              ? 'skd_triwulanan_$thn1'
              : 'skd_triwulanan';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fixed header + fixed first column (URAIAN) with export
                SizedBox(
                  height: 265,
                  width: screenWidth,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(
                      menuPadding: EdgeInsets.zero,
                    ),
                    child: AdaptiveTableLayout<_SkdTriwulananRow>(
                      layoutMode: TableLayoutMode.table,
                      showSelection: false,
                      showPagination: false,
                      showSearch: false,
                      showPrint: false,
                      showExport: true,
                      density: TableDensity.comfortable,
                      items: tableRows,
                      rowKey: (row) => row.uraian,
                      exportOptions: TableExportOptions(
                        fileName: exportFileName,
                        includeTotals: false,
                        onExport: (format, bytes, exportedFileName) async {
                          await _showExportDestinationSheet(
                            scaffoldContext,
                            bytes,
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
                          fontSize: 13.5,
                          color: Colors.white,
                        ),
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                      columns: [
                        AdaptiveTableColumn<_SkdTriwulananRow>(
                          id: 'uraian',
                          title: 'URAIAN',
                          width: screenWidth * 0.28,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          cellBuilder: (_, row) => SizedBox(
                            height: _rowHeight,
                            child: Center(
                              child: Text(
                                row.uraian,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _metricColumn(
                          id: 'trw1',
                          title: 'Trw 1',
                          width: screenWidth * 0.24,
                          getter: (row) => row.trw1,
                        ),
                        _metricColumn(
                          id: 'trw2',
                          title: 'Trw 2',
                          width: screenWidth * 0.24,
                          getter: (row) => row.trw2,
                        ),
                        _metricColumn(
                          id: 'trw3',
                          title: 'Trw 3',
                          width: screenWidth * 0.24,
                          getter: (row) => row.trw3,
                        ),
                        _metricColumn(
                          id: 'trw4',
                          title: 'Trw 4',
                          width: screenWidth * 0.24,
                          getter: (row) => row.trw4,
                        ),
                      ],
                      valueProviders: {
                        'uraian': (row) => row.uraian,
                        'trw1': (row) => row.trw1,
                        'trw2': (row) => row.trw2,
                        'trw3': (row) => row.trw3,
                        'trw4': (row) => row.trw4,
                      },
                    ),
                  ),
                ),

                const Divider(thickness: 1),
                const SizedBox(height: 8),

                // Notes
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Keterangan:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'IPKP (Indeks Persepsi Kualitas Pelayanan) dan IPAK (Indeks Persepsi Anti Korupsi) Triwulanan didapat dari Survei Kebutuhan Data (SKD) Triwulanan pada pengguna Layanan PST (Pelayanan Statistik Terpadu) di BPS Cilacap',
                        style: TextStyle(
                          fontWeight: FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Sumber: BPS Kabupaten Cilacap',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.normal,
                          fontSize: 12,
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
    );
  }
}