import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:bps_cilacap/format_angka.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const JumlahPendudukUmurB());

class RowPendudukUmur {
  final String label;
  final double laki;
  final double perempuan;
  final bool isTotal;

  const RowPendudukUmur({
    required this.label,
    required this.laki,
    required this.perempuan,
    this.isTotal = false,
  });

  double get total => laki + perempuan;
}

class JumlahPendudukUmurB extends StatefulWidget {
  const JumlahPendudukUmurB({super.key});

  @override
  State<JumlahPendudukUmurB> createState() => _JumlahPendudukUmurBState();
}

class _JumlahPendudukUmurBState extends State<JumlahPendudukUmurB> {
  late Future<List<Data>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = fetchData();
  }

  double _parseDouble(String value) =>
      double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;

  // Format angka untuk tampilan di layar aplikasi
  String _formatNumber(double value) => Format.convertTo(value, 0);

  // Format angka dengan pemisah ribuan untuk ekspor Word & PDF
  String _formatRibuan(Object? v) {
    if (v == null) return '0';
    if (v is num) return Format.convertTo(v.toDouble(), 0);
    final parsed = double.tryParse(v.toString());
    return parsed != null ? Format.convertTo(parsed, 0) : v.toString();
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

  /// Transposes the Laki-laki and Perempuan records so each field (a..p, total)
  /// becomes a row, and Laki-laki / Perempuan / Lk+Pr are columns.
  List<RowPendudukUmur> _buildTransposedRows(List<Data> allItems) {
    if (allItems.isEmpty) return [];

    // 1-based row 13 -> index 12; 1-based row 14 -> index 13.
    final int idxRow13 = 12;
    final int idxRow14 = 13;

    if (allItems.length <= idxRow13) {
      return [];
    }

    final Data row13 = allItems[idxRow13];
    final Data row14 = allItems.length > idxRow14 ? allItems[idxRow14] : row13;

    // Assign row 13 as Laki-laki and row 14 as Perempuan (or swap if reversed in your data)
    final Data lakiItem = row13;
    final Data perempuanItem = row14;

    final fieldEntries = <MapEntry<String, String Function(Data)>>[
      MapEntry('0 - 4', (d) => d.a),
      MapEntry('5 - 9', (d) => d.b),
      MapEntry('10 - 14', (d) => d.c),
      MapEntry('15 - 19', (d) => d.d),
      MapEntry('20 - 24', (d) => d.e),
      MapEntry('25 - 29', (d) => d.f),
      MapEntry('30 - 34', (d) => d.g),
      MapEntry('35 - 39', (d) => d.h),
      MapEntry('40 - 44', (d) => d.i),
      MapEntry('45 - 49', (d) => d.j),
      MapEntry('50 - 54', (d) => d.k),
      MapEntry('55 - 59', (d) => d.l),
      MapEntry('60 - 64', (d) => d.m),
      MapEntry('65 - 69', (d) => d.n),
      MapEntry('70 - 74', (d) => d.o),
      MapEntry('75+', (d) => d.p),
    ];

    final rows = <RowPendudukUmur>[];

    for (final entry in fieldEntries) {
      rows.add(
        RowPendudukUmur(
          label: entry.key,
          laki: _parseDouble(entry.value(lakiItem)),
          perempuan: _parseDouble(entry.value(perempuanItem)),
        ),
      );
    }

    rows.add(
      RowPendudukUmur(
        label: 'Jumlah',
        laki: _parseDouble(lakiItem.total),
        perempuan: _parseDouble(perempuanItem.total),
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

              final List<Data> allItems = snapshot.data ?? [];
              final List<RowPendudukUmur> items =
                  snapshot.connectionState == ConnectionState.waiting
                      ? []
                      : _buildTransposedRows(allItems);

              // Ambil tahun dari baris yang dipakai (index 16 / row 17, atau fallback ke item pertama)
              final String tahunExport = allItems.length > 12
                  ? allItems[12].tahun.trim()
                  : (allItems.isNotEmpty ? allItems.first.tahun.trim() : '');

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AdaptiveTableLayout<RowPendudukUmur>(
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
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'kelompok_umur',
                          title: 'Kelompok\nUmur',
                          width: screenWidth * 0.35,
                          pin: ColumnPin.start,
                          alignment: TableColumnAlignment.center,
                          headerBuilder: (context) =>
                              _centeredHeader('Kelompok Umur', leftPadding: 10),
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.center,
                              child: Text(
                                row.label,
                                style: TextStyle(
                                  fontWeight: row.isTotal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                  color: const Color.fromARGB(255, 17, 17, 17),
                                ),
                              ),
                            );
                          },
                        ),
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'laki',
                          title: 'Lk',
                          width: screenWidth * 0.25,
                          alignment: TableColumnAlignment.end,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk', leftPadding: 15),
                          // Pemisah ribuan untuk ekspor Word & PDF
                          valueFormatter: _formatRibuan,
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                _formatNumber(row.laki),
                                textAlign: TextAlign.right,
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
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'perempuan',
                          title: 'Pr',
                          width: screenWidth * 0.25,
                          alignment: TableColumnAlignment.end,
                          headerBuilder: (context) =>
                              _centeredHeader('Pr', leftPadding: 15),
                          // Pemisah ribuan untuk ekspor Word & PDF
                          valueFormatter: _formatRibuan,
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                _formatNumber(row.perempuan),
                                textAlign: TextAlign.right,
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
                        AdaptiveTableColumn<RowPendudukUmur>(
                          id: 'total',
                          title: 'Lk+Pr',
                          width: screenWidth * 0.28,
                          alignment: TableColumnAlignment.end,
                          headerBuilder: (context) =>
                              _centeredHeader('Lk+Pr', leftPadding: 10),
                          // Pemisah ribuan untuk ekspor Word & PDF
                          valueFormatter: _formatRibuan,
                          cellBuilder: (context, row) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                _formatNumber(row.total),
                                textAlign: TextAlign.right,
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
                      ],

                      // Mengembalikan tipe int agar kolom Lk, Pr, dan Lk+Pr diekspor sebagai Number (bukan Text) di Excel
                      valueProviders: {
                        'kelompok_umur': (r) => r.label,
                        'laki': (r) => r.laki.round(),
                        'perempuan': (r) => r.perempuan.round(),
                        'total': (r) => r.total.round(),
                      },

                      // Pengaturan Ekspor: Tampilkan pilihan Simpan ke HP atau Kirim ke Drive/Email
                      showExport: true,
                      showPrint: false,
                      exportOptions: TableExportOptions(
                        fileName: tahunExport.isNotEmpty
                            ? 'penduduk_by_umur&jeniskelamin_$tahunExport'
                            : 'penduduk_by_umur&jeniskelamin',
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
                            'Sumber Data : Hasil Proyeksi Penduduk dan Sensus Penduduk',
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
      ),
    );
  }
}

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/penduduk');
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
  final String gender;
  final String a;
  final String b;
  final String c;
  final String d;
  final String e;
  final String f;
  final String g;
  final String h;
  final String i;
  final String j;
  final String k;
  final String l;
  final String m;
  final String n;
  final String o;
  final String p;
  final String total;
  final String tahun;
  final String created_at;
  final String updated_at;

  Data({
    required this.id,
    required this.gender,
    required this.a,
    required this.b,
    required this.c,
    required this.d,
    required this.e,
    required this.f,
    required this.g,
    required this.h,
    required this.i,
    required this.j,
    required this.k,
    required this.l,
    required this.m,
    required this.n,
    required this.o,
    required this.p,
    required this.total,
    required this.tahun,
    required this.created_at,
    required this.updated_at,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      id: json['id'],
      gender: json['gender']?.toString() ?? '',
      a: json['a']?.toString() ?? '0',
      b: json['b']?.toString() ?? '0',
      c: json['c']?.toString() ?? '0',
      d: json['d']?.toString() ?? '0',
      e: json['e']?.toString() ?? '0',
      f: json['f']?.toString() ?? '0',
      g: json['g']?.toString() ?? '0',
      h: json['h']?.toString() ?? '0',
      i: json['i']?.toString() ?? '0',
      j: json['j']?.toString() ?? '0',
      k: json['k']?.toString() ?? '0',
      l: json['l']?.toString() ?? '0',
      m: json['m']?.toString() ?? '0',
      n: json['n']?.toString() ?? '0',
      o: json['o']?.toString() ?? '0',
      p: json['p']?.toString() ?? '0',
      total: json['total']?.toString() ?? '0',
      tahun: json['tahun']?.toString() ?? '',
      created_at: json['created_at']?.toString() ?? '',
      updated_at: json['updated_at']?.toString() ?? '',
    );
  }
}