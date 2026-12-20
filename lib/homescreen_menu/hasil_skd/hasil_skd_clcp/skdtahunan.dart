import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/restAPI/repository_skd_tahunan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _SkdRow {
  final String tahun;
  final String ikk;
  final String ipak;

  const _SkdRow({
    required this.tahun,
    required this.ikk,
    required this.ipak,
  });
}

class SkdTahunan extends StatefulWidget {
  const SkdTahunan({Key? key}) : super(key: key);

  @override
  State<SkdTahunan> createState() => _SkdTahunanState();
}

RepositorySkdTahunan repositoryskdtahunan = RepositorySkdTahunan();

class _SkdTahunanState extends State<SkdTahunan> {
  static const Color _bluePrimary = Color(0xFF0D47A1);

  late final Future<List<dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = repositoryskdtahunan.getData().then(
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

  @override
  Widget build(BuildContext context) {
    final screenWidth =
        MediaQuery.of(context).size.width -
        MediaQuery.of(context).padding.left -
        MediaQuery.of(context).padding.right;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hasil SKD Tahunan Kab. Cilacap',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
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

          final isiskdtahunan = snapshot.data ?? const <dynamic>[];
          if (isiskdtahunan.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final item = isiskdtahunan[0];
          final String tahunStr = (item.tahun ?? '').toString();

          final String thn1 =
              tahunStr.length >= 4 ? tahunStr.substring(0, 4) : '';
          final String thn2 =
              tahunStr.length >= 9 ? tahunStr.substring(5, 9) : '';
          final String thn3 =
              tahunStr.length >= 14 ? tahunStr.substring(10, 14) : '';
          final String thn4 =
              tahunStr.length >= 19 ? tahunStr.substring(15, 19) : '';

          final String kabupaten = (item.wilayah ?? '').toString();

          final List<_SkdRow> tableRows = [
            _SkdRow(
              tahun: thn1,
              ikk: (item.ikk_n1 ?? '').toString(),
              ipak: (item.ipak_n1 ?? '').toString(),
            ),
            _SkdRow(
              tahun: thn2,
              ikk: (item.ikk_n2 ?? '').toString(),
              ipak: (item.ipak_n2 ?? '').toString(),
            ),
            _SkdRow(
              tahun: thn3,
              ikk: (item.ikk_n3 ?? '').toString(),
              ipak: (item.ipak_n3 ?? '').toString(),
            ),
            _SkdRow(
              tahun: thn4,
              ikk: (item.ikk_n4 ?? '').toString(),
              ipak: (item.ipak_n4 ?? '').toString(),
            ),
          ];

          final String yearRange = (thn1.isNotEmpty && thn4.isNotEmpty)
              ? '$thn1-$thn4'
              : tahunStr.replaceAll(RegExp(r'[^0-9-]'), '');
          final String baseName =
              'skd_tahunan_${kabupaten.toLowerCase().replaceAll(' ', '_')}';
          final String exportFileName =
              yearRange.isNotEmpty ? '${baseName}_$yearRange' : baseName;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 4,
                  ),
                  child: Text(
                    'Hasil Survei Kebutuhan Data (SKD) Tahunan pada PST\n'
                    'BPS Kabupaten $kabupaten Tahun $thn4',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Robo',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                // Blue AdaptiveTableLayout with Export
                SizedBox(
                  height: 352,
                  width: screenWidth,
                  child: PopupMenuTheme(
                    data: const PopupMenuThemeData(
                      menuPadding: EdgeInsets.zero,
                    ),
                    child: AdaptiveTableLayout<_SkdRow>(
                      layoutMode: TableLayoutMode.table,
                      showSelection: false,
                      showPagination: false,
                      showSearch: false,
                      showPrint: false,
                      showExport: true,
                      items: tableRows,
                      rowKey: (row) => row.tahun,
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
                          fontSize: 15,
                          color: Colors.white,
                        ),
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),
                      columns: [
                        AdaptiveTableColumn<_SkdRow>(
                          id: 'tahun',
                          title: 'TAHUN',
                          width: screenWidth * 0.42,
                          alignment: TableColumnAlignment.center,
                          cellBuilder: (_, row) => Center(
                            child: Text(
                              row.tahun,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w500,
                                color: Color.fromARGB(255, 17, 17, 17),
                              ),
                            ),
                          ),
                        ),
                        AdaptiveTableColumn<_SkdRow>(
                          id: 'ikk',
                          title: 'IKK',
                          width: screenWidth * 0.27,
                          alignment: TableColumnAlignment.center,
                          cellBuilder: (_, row) => Center(
                            child: Text(
                              row.ikk,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: Color.fromRGBO(15, 121, 153, 1),
                              ),
                            ),
                          ),
                        ),
                        AdaptiveTableColumn<_SkdRow>(
                          id: 'ipak',
                          title: 'IPAK',
                          width: screenWidth * 0.27,
                          alignment: TableColumnAlignment.center,
                          cellBuilder: (_, row) => Center(
                            child: Text(
                              row.ipak,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: Color.fromRGBO(15, 121, 153, 1),
                              ),
                            ),
                          ),
                        ),
                      ],
                      valueProviders: {
                        'tahun': (row) => row.tahun,
                        'ikk': (row) => row.ikk,
                        'ipak': (row) => row.ipak,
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
                        'IKK (Indeks Kepuasaan Konsumen) dan IPAK (Indeks Persepsi Anti Korupsi) didapat dari Survei Kebutuhan Data (SKD) pada pengguna Layanan PST (Pelayanan Statistik Terpadu) di BPS Cilacap',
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
                       SizedBox(height: 6),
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