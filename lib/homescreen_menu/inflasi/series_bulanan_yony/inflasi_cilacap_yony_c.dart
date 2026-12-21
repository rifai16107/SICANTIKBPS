// ignore_for_file: camel_case_types, library_private_types_in_public_api

import 'dart:io';
import 'dart:typed_data';

import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/inflasi/grafik_inflasi/body_grafik_inflasi_bulanan_yony.dart';
import 'package:bps_cilacap/restAPI/repository_inflasi_yony.dart';
import 'package:flutter/material.dart';
import 'package:flutter_table_layout/flutter_table_layout.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class _InflasiYonyRowData {
  final String kelompok;
  final double inflasi;
  final double andil;
  final bool isTotal;

  const _InflasiYonyRowData({
    required this.kelompok,
    required this.inflasi,
    required this.andil,
    this.isTotal = false,
  });
}

class InflasiBulananYonyC extends StatefulWidget {
  const InflasiBulananYonyC({Key? key}) : super(key: key);

  @override
  State<InflasiBulananYonyC> createState() => _InflasiBulananYonyCState();
}

class _InflasiBulananYonyCState extends State<InflasiBulananYonyC> {
  final RepositoryInflasiYony repositoryInflasiYony = RepositoryInflasiYony();
  late final Future<dynamic> _futureData = repositoryInflasiYony.getData();

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const double _firstColWidth = 185.0;
  static const double _numColWidth = 115.0;
  static const double _headerRowHeight = 46.0;
  static const double _totalRowHeight = 28.0;
  static const double _colGapFillBleed = 20.0;
  static const double _tableContainerHeight = 460.0;

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  dynamic _readField(dynamic item, String key) {
    if (item == null) return null;
    if (item is Map) return item[key];
    try {
      final d = item as dynamic;
      switch (key) {
        case 'bulan':
          return d.bulan;
        case 'tahun':
          return d.tahun;
        case 'periode':
          return d.periode;
        case 'sembako':
          return d.sembako;
        case 'sandang':
          return d.sandang;
        case 'perumahan':
          return d.perumahan;
        case 'perlengkapan':
          return d.perlengkapan;
        case 'kesehatan':
          return d.kesehatan;
        case 'transportasi':
          return d.transportasi;
        case 'informasi':
          return d.informasi;
        case 'rekreasi':
          return d.rekreasi;
        case 'pendidikan':
          return d.pendidikan;
        case 'penyedia_pangan':
          return d.penyedia_pangan;
        case 'perawatan_pribadi':
          return d.perawatan_pribadi;
        case 'total':
          return d.total;
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  String _extractMonthYearSuffix(List rawList) {
    if (rawList.isEmpty) return '';
    final target = rawList.length > 5 ? rawList[5] : rawList.last;

    final rawBulan = (_readField(target, 'bulan') ?? '').toString().trim();
    final rawTahun = (_readField(target, 'tahun') ?? '').toString().trim();
    final rawPeriode = (_readField(target, 'periode') ?? '').toString().trim();

    String year = '';
    final yearSource = '$rawTahun $rawPeriode $rawBulan';
    final yearMatch = RegExp(r'(19|20)\d{2}').firstMatch(yearSource);
    if (yearMatch != null) {
      year = yearMatch.group(0)!;
    }

    String month = '';
    final monthText = '$rawBulan $rawPeriode'.toLowerCase();
    const bulanMap = <String, String>{
      'januari': 'januari',
      'jan': 'januari',
      'februari': 'februari',
      'feb': 'februari',
      'maret': 'maret',
      'mar': 'maret',
      'april': 'april',
      'apr': 'april',
      'mei': 'mei',
      'juni': 'juni',
      'jun': 'juni',
      'juli': 'juli',
      'jul': 'juli',
      'agustus': 'agustus',
      'agu': 'agustus',
      'september': 'september',
      'sep': 'september',
      'oktober': 'oktober',
      'okt': 'oktober',
      'november': 'november',
      'nov': 'november',
      'desember': 'desember',
      'des': 'desember',
    };

    for (final entry in bulanMap.entries) {
      if (monthText.contains(entry.key)) {
        month = entry.value;
        break;
      }
    }

    if (month.isEmpty) {
      final numMatch = RegExp(r'\b(0?[1-9]|1[0-2])\b').firstMatch(rawBulan);
      if (numMatch != null) {
        month = numMatch.group(0)!.padLeft(2, '0');
      }
    }

    return '$month$year'.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
  }

  List<_InflasiYonyRowData> _mapRows(List isiInflasi) {
    if (isiInflasi.length < 6) return const [];

    final inflasiItem = isiInflasi[5];
    final andilItem = isiInflasi[4];

    const groups = <List<String>>[
      ['Makanan, Minuman, Tembakau', 'sembako'],
      ['Pakaian & Alas Kaki', 'sandang'],
      ['Perumahan, Air, Listrik & Bahan Bakar', 'perumahan'],
      ['Perlengkapan, Peralatan & Pemeliharaan Rutin Rumah Tangga', 'perlengkapan'],
      ['Kesehatan', 'kesehatan'],
      ['Transportasi', 'transportasi'],
      ['Informasi, Komunikasi, Keuangan', 'informasi'],
      ['Rekreasi, Olahraga & Budaya', 'rekreasi'],
      ['Pendidikan', 'pendidikan'],
      ['Penyedia Makanan & Minuman/Restoran', 'penyedia_pangan'],
      ['Perawatan Pribadi & Jasa Lainnya', 'perawatan_pribadi'],
    ];

    final rows = groups.map((g) {
      final label = g[0];
      final key = g[1];
      return _InflasiYonyRowData(
        kelompok: label,
        inflasi: _num(_readField(inflasiItem, key)),
        andil: _num(_readField(andilItem, key)),
      );
    }).toList();

    rows.add(
      _InflasiYonyRowData(
        kelompok: 'Umum',
        inflasi: _num(_readField(inflasiItem, 'total')),
        andil: _num(_readField(andilItem, 'total')),
        isTotal: true,
      ),
    );

    return rows;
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

  /// Opsi 1: Simpan langsung ke Internal Storage HP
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

  Widget _headerCell(String title) => SizedBox(
        height: _headerRowHeight,
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
              height: 1.1,
              color: Colors.white,
            ),
          ),
        ),
      );

  Widget _dataCell(
    _InflasiYonyRowData row,
    String text, {
    required bool isNumeric,
  }) {
    final bool isTotalRow = row.isTotal;

    final Widget textChild = Text(
      text,
      maxLines: isNumeric ? 1 : null,
      softWrap: !isNumeric,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontWeight: isTotalRow ? FontWeight.bold : FontWeight.normal,
        fontSize: isTotalRow ? 13.0 : 12.5,
        height: 1.05,
        color: isTotalRow ? Colors.white : Colors.black,
      ),
    );

    if (!isTotalRow) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Align(
          alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
          child: textChild,
        ),
      );
    }

    return SizedBox(
      height: _totalRowHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: -_colGapFillBleed,
            right: -_colGapFillBleed,
            child: const ColoredBox(color: _bluePrimary),
          ),
          Align(
            alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: textChild,
            ),
          ),
        ],
      ),
    );
  }

  AdaptiveTableColumn<_InflasiYonyRowData> _numCol(
    String id,
    String headerTitle,
    String exportTitle,
    double Function(_InflasiYonyRowData) getter, {
    required int decimals,
  }) {
    return AdaptiveTableColumn<_InflasiYonyRowData>(
      id: id,
      title: exportTitle,
      width: _numColWidth,
      alignment: TableColumnAlignment.center,
      headerBuilder: (_) => _headerCell(headerTitle),
      valueFormatter: (v) => Format.convertTo((v as double?) ?? 0.0, decimals),
      cellBuilder: (_, row) => _dataCell(
        row,
        Format.convertTo(getter(row), decimals),
        isNumeric: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: FutureBuilder<dynamic>(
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

          final rawList = snapshot.data is List ? snapshot.data as List : [];
          final rows = _mapRows(rawList);

          if (rows.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final String monthYear = _extractMonthYearSuffix(rawList);
          final String fileName = monthYear.isNotEmpty
              ? 'inflasi_yony_$monthYear'
              : 'inflasi_yony';

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 84),
            children: [
              SizedBox(
                width: screenWidth,
                height: _tableContainerHeight,
                child: AdaptiveTableLayout<_InflasiYonyRowData>(
                  items: rows,
                  isLoading: snapshot.connectionState == ConnectionState.waiting,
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
                    rowBackgroundColor: const Color(0xFFF5FAFF),
                    alternateRowBackgroundColor: const Color(0xFFE3F2FD),
                    useAlternateRows: true,
                  ),
                  columns: [
                    AdaptiveTableColumn<_InflasiYonyRowData>(
                      id: 'kelompok',
                      title: 'Kelompok Pengeluaran',
                      width: _firstColWidth,
                      pin: ColumnPin.start,
                      alignment: TableColumnAlignment.center,
                      headerBuilder: (_) =>
                          _headerCell('Kelompok\nPengeluaran'),
                      cellBuilder: (_, row) =>
                          _dataCell(row, row.kelompok, isNumeric: false),
                    ),
                    _numCol(
                      'inflasi',
                      'Inflasi',
                      'Inflasi',
                      (r) => r.inflasi,
                      decimals: 2,
                    ),
                    _numCol(
                      'andil',
                      'Andil\nInflasi',
                      'Andil Inflasi',
                      (r) => r.andil,
                      decimals: 4,
                    ),
                  ],
                  valueProviders: {
                    'kelompok': (d) => d.kelompok,
                    'inflasi': (d) => d.inflasi,
                    'andil': (d) => d.andil,
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 6, right: 6, bottom: 6),
                child: Text(
                  'Sumber Data : BPS, diolah dari berbagai sumber.',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Inflasi Year on Year (y-on-y) bulan ke-n mengitung inflasi bulan ke-n tahun N terhadap bulan ke-n tahun (N-1).',
                      style: TextStyle(fontSize: 11),
                    ),
                    Text(
                      'Tahun 2023 menggunakan tahun dasar 2018.',
                      style: TextStyle(fontSize: 11),
                    ),
                    Text(
                      'Tahun 2024 s.d. saat ini menggunakan tahun dasar 2022',
                      style: TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            CustomPageRoute(
              child: const BodyGrafikInflasiBulananYony(),
              direction: AxisDirection.left,
            ),
          );
        },
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        mini: true,
        child: const Icon(Icons.bar_chart),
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
  ) =>
      SlideTransition(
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