import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/jumlah_penduduk/proyeksi/body_grafik_pddk_kecamatan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const JumlahPendudukKecamatanE());

class JumlahPendudukKecamatanE extends StatefulWidget {
  const JumlahPendudukKecamatanE({super.key});

  @override
  State<JumlahPendudukKecamatanE> createState() =>
      _JumlahPendudukKecamatanEState();
}

class _JumlahPendudukKecamatanEState extends State<JumlahPendudukKecamatanE> {
  late Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  /// Bold only for exact "Kab. Cilacap"
  bool _isCilacapBoldRow(Data data) {
    return data.kecamatan.trim().toLowerCase() == 'kab. cilacap';
  }

  // Parse as int so exported Excel/PDF numbers don't get ".00" decimals
  int _parseInt(String value) =>
      int.tryParse(value.trim()) ?? double.tryParse(value.trim())?.round() ?? 0;

  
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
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
                    child: Icon(Icons.download_rounded, color: Color(0xFF0D47A1)),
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

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: FutureBuilder<List<Data>>(
            future: _futureData,
            builder: (scaffoldContext, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final items = snapshot.data ?? [];
              final tahunExport = items.isNotEmpty ? items.first.tahun : '';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AdaptiveTableLayout<Data>(
                      items: items,
                      isLoading:
                          snapshot.connectionState == ConnectionState.waiting,
                      layoutMode: TableLayoutMode.table,
                      fillHeight: true,
                      showPagination: false,
                      showSelection: false,
                      showSearch: false,
                      density: TableDensity.compact,

                      theme: AdaptiveTableTheme.light(
                        scaffoldContext,
                        accentColor: const Color(0xFF0D47A1),
                      ).copyWith(
                        headerBackgroundColor: const Color(0xFF0D47A1),
                        headerTextStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                        rowBackgroundColor: const Color(0xFFF5FAFF),
                        alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                        useAlternateRows: true,
                      ),

                      // Definisi Kolom (Semua Header Center, Data Angka Right Align)
                      columns: [
                        AdaptiveTableColumn<Data>(
                          id: 'wilayah',
                          title: 'Kecamatan',
                          width: screenWidth * 0.37,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.start,
                          headerBuilder: (context) =>
                              _centeredHeader('Kecamatan'),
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
                          id: 'lk',
                          title: 'Lk',
                          width: screenWidth * 0.26,
                          alignment: TableColumnAlignment.end,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk', leftPadding: 25),
                          valueFormatter: (v) =>
                              Format.convertTo((v as num?)?.toDouble(), 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final val = _parseInt(data.lk);
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(val.toDouble(), 0),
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
                          id: 'pr',
                          title: 'Pr',
                          width: screenWidth * 0.26,
                          alignment: TableColumnAlignment.end,
                          headerBuilder: (context) =>
                              _centeredHeader('Pr', leftPadding: 25),
                          valueFormatter: (v) =>
                              Format.convertTo((v as num?)?.toDouble(), 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final val = _parseInt(data.pr);
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(val.toDouble(), 0),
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
                          id: 'lkpr',
                          title: 'Lk+Pr',
                          width: screenWidth * 0.30,
                          alignment: TableColumnAlignment.end,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk+Pr', leftPadding: 18),
                          valueFormatter: (v) =>
                              Format.convertTo((v as num?)?.toDouble(), 0),
                          cellBuilder: (context, data) {
                            final isBold = _isCilacapBoldRow(data);
                            final totalVal =
                                _parseInt(data.lk) + _parseInt(data.pr);
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                Format.convertTo(totalVal.toDouble(), 0),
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

                      // Nilai data untuk sorting, pencarian, serta ekspor Excel & PDF
                      valueProviders: {
                        'wilayah': (d) => d.kecamatan,
                        'lk': (d) => _parseInt(d.lk),
                        'pr': (d) => _parseInt(d.pr),
                        'lkpr': (d) => _parseInt(d.lk) + _parseInt(d.pr),
                      },

                      // Pengaturan Ekspor: Tampilkan pilihan Simpan ke HP atau Kirim ke Drive/Email
                      showExport: true,
                      showPrint: false,
                      exportOptions: TableExportOptions(
                        fileName: tahunExport.isNotEmpty
                            ? 'jumlah_penduduk_kabupaten_cilacap_$tahunExport'
                            : 'jumlah_penduduk_kabupaten_cilacap',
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
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Sumber Data : Hasil Proyeksi Penduduk dan Sensus Penduduk',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        FloatingActionButton(
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true).push(
                              CustomPageRoute(
                                child: const GrafikKecamatanFullScreenPage(),
                                direction: AxisDirection.left,
                              ),
                            );
                          },
                          foregroundColor: Colors.blue,
                          mini: true,
                          elevation: 2,
                          child: const Icon(Icons.bar_chart_sharp),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class GrafikKecamatanFullScreenPage extends StatelessWidget {
  const GrafikKecamatanFullScreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: const SafeArea(
        child: SizedBox.expand(child: BodyGrafikPddkKecamatan()),
      ),
    );
  }
}

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/penduduk-kecamatan');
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
  final String kecamatan;
  final String lk;
  final String pr;
  final String tahun;

  Data({
    required this.id,
    required this.kecamatan,
    required this.lk,
    required this.pr,
    required this.tahun,
  });

  
  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      kecamatan: json['kecamatan']?.toString() ?? '',
      lk: json['lk']?.toString() ?? '0',
      pr: json['pr']?.toString() ?? '0',
      tahun: json['tahun']?.toString() ?? '',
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
