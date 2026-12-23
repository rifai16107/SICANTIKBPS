// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class RepositoryLajuadhkLuTrw {
  static const _url = 'https://bps-3301-asap.my.id/api/pdrb-trw-laju';

  Future<List<ModelLajuadhkTrwLu>> getData() async {
    final res = await http.get(Uri.parse(_url));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat data PDRB (${res.statusCode}).');
    }
    final data =
        (jsonDecode(res.body) as Map<String, dynamic>)['data'] as List? ??
        const [];
    return data
        .map((e) => ModelLajuadhkTrwLu.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class ModelLajuadhkTrwLu {
  final int id;
  final String komponen;
  final String cc_trw1, cc_trw2, cc_trw3, cc_trw4, cc_total;
  final String tahun;

  ModelLajuadhkTrwLu({
    required this.id,
    required this.komponen,
    required this.cc_trw1,
    required this.cc_trw2,
    required this.cc_trw3,
    required this.cc_trw4,
    required this.cc_total,
    required this.tahun,
  });

  factory ModelLajuadhkTrwLu.fromJson(Map<String, dynamic> json) {
    String s(String k) => json[k]?.toString() ?? '';
    return ModelLajuadhkTrwLu(
      id: int.tryParse(s('id')) ?? 0,
      komponen: s('komponen'),
      cc_trw1: s('cc_trw1'),
      cc_trw2: s('cc_trw2'),
      cc_trw3: s('cc_trw3'),
      cc_trw4: s('cc_trw4'),
      cc_total: s('cc_total'),
      tahun: s('tahun'),
    );
  }
}

enum _ExportFormat { xlsx, csv, doc, pdf }

class _Col {
  final String id, label, groupLabel;
  final int? valueIndex;
  final double width;
  bool visible, pinned;

  _Col({
    required this.id,
    required this.label,
    required this.groupLabel,
    required this.valueIndex,
    required this.width,
    this.pinned = false,
  }) : visible = true;
}

class _RowData {
  final String label;
  final List<String> values;
  final bool isSummary;

  const _RowData({
    required this.label,
    required this.values,
    this.isSummary = false,
  });
}

class _YearGroup {
  final String year;
  final List<_RowData> rows;

  const _YearGroup({required this.year, required this.rows});
}

class LajuadhkccLuTrwA extends StatefulWidget {
  const LajuadhkccLuTrwA({super.key});

  @override
  State<LajuadhkccLuTrwA> createState() => _LajuadhkccLuTrwAState();
}

class _LajuadhkccLuTrwAState extends State<LajuadhkccLuTrwA> {
  static const _blue = Color(0xFF0D47A1);
  static const _rowEven = Color(0xFFF5FAFF);
  static const _rowOdd = Color(0xFFE3F2FD);
  static const _mainGroupTitle = 'Laju Pertumbuhan PDRB dengan Migas';

  final _repo = RepositoryLajuadhkLuTrw();
  late final Future<List<ModelLajuadhkTrwLu>> _futureData;
  final _pinnedScroll = ScrollController();
  final _bodyScroll = ScrollController();
  final _pageController = PageController();
  final _colBtnKey = GlobalKey();
  final _exportBtnKey = GlobalKey();

  bool _syncing = false;
  int _activePage = 0;
  late List<_Col> _cols;

  @override
  void initState() {
    super.initState();
    _cols = _defaultCols();
    _futureData = _repo.getData();
    _pinnedScroll.addListener(() => _sync(_pinnedScroll, _bodyScroll));
    _bodyScroll.addListener(() => _sync(_bodyScroll, _pinnedScroll));
  }

  List<_Col> _defaultCols() => [
    _Col(
      id: 'komponen',
      label: 'Lapangan Usaha',
      groupLabel: 'Lapangan Usaha',
      valueIndex: null,
      width: 156,
      pinned: true,
    ),
    _Col(
      id: 'cc_trw1',
      label: 'Trw 1',
      groupLabel: _mainGroupTitle,
      valueIndex: 0,
      width: 108,
    ),
    _Col(
      id: 'cc_trw2',
      label: 'Trw 2',
      groupLabel: _mainGroupTitle,
      valueIndex: 1,
      width: 108,
    ),
    _Col(
      id: 'cc_trw3',
      label: 'Trw 3',
      groupLabel: _mainGroupTitle,
      valueIndex: 2,
      width: 108,
    ),
    _Col(
      id: 'cc_trw4',
      label: 'Trw 4',
      groupLabel: _mainGroupTitle,
      valueIndex: 3,
      width: 108,
    ),
    _Col(
      id: 'cc_total',
      label: 'Tahunan',
      groupLabel: _mainGroupTitle,
      valueIndex: 4,
      width: 118,
    ),
  ];

  void _sync(ScrollController src, ScrollController dst) {
    if (_syncing || !src.hasClients || !dst.hasClients) return;
    _syncing = true;
    dst.jumpTo(src.offset.clamp(0.0, dst.position.maxScrollExtent));
    _syncing = false;
  }

  @override
  void dispose() {
    _pinnedScroll.dispose();
    _bodyScroll.dispose();
    _pageController.dispose();
    super.dispose();
  }

  String _yearOf(String raw) {
    final t = raw.trim();
    return t.length >= 4 ? t.substring(0, 4) : t;
  }

  List<_YearGroup> _groupByYear(List<ModelLajuadhkTrwLu> raw) {
    if (raw.isEmpty) return const [];
    final slice = raw.length >= 23 ? raw.sublist(19, 23) : raw;
    final map = <String, List<ModelLajuadhkTrwLu>>{};
    for (final item in slice) {
      final y = _yearOf(item.tahun);
      map.putIfAbsent(y.isEmpty ? 'data' : y, () => []).add(item);
    }
    return map.entries.map((e) {
      final items = e.value;
      final rows = List.generate(items.length, (i) {
        final d = items[i];
        final isSummary =
            i == items.length - 1 ||
            d.komponen.toLowerCase().contains('total') ||
            d.komponen.toLowerCase().contains('pdrb');
        return _RowData(
          label: d.komponen,
          isSummary: isSummary,
          values: [
            d.cc_trw1,
            d.cc_trw2,
            d.cc_trw3,
            d.cc_trw4,
            d.cc_total,
          ],
        );
      });
      return _YearGroup(year: e.key, rows: rows);
    }).toList();
  }

  double? _tryNum(String raw) {
    var s = raw.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), '').trim();
    if (s.isEmpty) return null;

    final hasDot = s.contains('.');
    final hasComma = s.contains(',');

    if (hasDot && hasComma) {
      final lastDot = s.lastIndexOf('.');
      final lastComma = s.lastIndexOf(',');
      if (lastComma > lastDot) {
        // Format ID: 1.234.567,89
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        // Format US: 1,234,567.89
        s = s.replaceAll(',', '');
      }
    } else if (hasComma) {
      final parts = s.split(',');
      if (parts.length == 2 && parts[1].length <= 3) {
        s = '${parts[0]}.${parts[1]}';
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (hasDot) {
      final parts = s.split('.');
      if (parts.length > 2 || (parts.length == 2 && parts[1].length == 3)) {
        // Pemisah ribuan titik: 1.234.567 atau 1.234
        s = s.replaceAll('.', '');
      }
    }

    s = s.replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(s);
  }

  String _cellText(_RowData r, _Col c, {bool numFormat = false}) {
    if (c.valueIndex == null) return r.label;
    final v = r.values[c.valueIndex!];
    if (!numFormat) return v;
    final parsed = _tryNum(v);
    return parsed != null ? parsed.toStringAsFixed(2) : v;
  }

  String _csvEsc(String v) =>
      (v.contains(',') || v.contains('"') || v.contains('\n'))
      ? '"${v.replaceAll('"', '""')}"'
      : v;

  String _xmlEsc(String v) => v
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  String _colLetter(int i) {
    var n = i;
    var out = '';
    while (n >= 0) {
      out = String.fromCharCode(65 + (n % 26)) + out;
      n = (n ~/ 26) - 1;
    }
    return out;
  }

  List<_Col> get _visibleCols => _cols.where((c) => c.visible).toList();

  Uint8List _buildCsv(List<_RowData> rows) {
    final cols = _visibleCols;
    final sb = StringBuffer()
      ..writeln(cols.map((c) => _csvEsc(c.label)).join(','));
    for (final r in rows) {
      sb.writeln(
        cols
            .map((c) => _csvEsc(_cellText(r, c, numFormat: c.valueIndex != null)))
            .join(','),
      );
    }
    return Uint8List.fromList(utf8.encode('\uFEFF$sb'));
  }

  Uint8List _buildDoc(List<_RowData> rows, String title) {
    final cols = _visibleCols;
    final th = cols
        .map(
          (c) =>
              '<th style="background:#0D47A1;color:#fff;padding:6px;">${_xmlEsc(c.label)}</th>',
        )
        .join();
    final tr = rows.map((r) {
      final fw = r.isSummary ? 'font-weight:bold;' : '';
      final td = cols
          .map(
            (c) =>
                '<td style="border:1px solid #bbb;padding:5px;$fw">${_xmlEsc(_cellText(r, c, numFormat: c.valueIndex != null))}</td>',
          )
          .join();
      return '<tr>$td</tr>';
    }).join();
    return Uint8List.fromList(
      utf8.encode(
        '<!DOCTYPE html><html><head><meta charset="utf-8"></head><body>'
        '<h3>${_xmlEsc(title)}</h3><table border="1" cellspacing="0" cellpadding="4">'
        '<thead><tr>$th</tr></thead><tbody>$tr</tbody></table></body></html>',
      ),
    );
  }

  Uint8List _buildXlsx(List<_RowData> rows) {
    final cols = _visibleCols;
    final sheetRows = StringBuffer();

    String rowXml(int rNum, Iterable<String> cells) {
      final b = StringBuffer('<row r="$rNum">');
      var i = 0;
      for (final cell in cells) {
        b.write(cell.replaceFirst('__R__', '${_colLetter(i++)}$rNum'));
      }
      return (b..write('</row>')).toString();
    }

    sheetRows.write(
      rowXml(
        1,
        cols.map(
          (c) =>
              '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(c.groupLabel)}</t></is></c>',
        ),
      ),
    );
    sheetRows.write(
      rowXml(
        2,
        cols.map(
          (c) =>
              '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(c.label)}</t></is></c>',
        ),
      ),
    );

    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      sheetRows.write(
        rowXml(
          i + 3,
          cols.map((c) {
            if (c.valueIndex == null) {
              return '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(r.label)}</t></is></c>';
            }
            final rawVal = r.values[c.valueIndex!];
            final numVal = _tryNum(rawVal);
            if (numVal == null) {
              return '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(rawVal)}</t></is></c>';
            }
            return '<c r="__R__" s="1"><v>${numVal.toStringAsFixed(2)}</v></c>';
          }),
        ),
      );
    }

    const contentTypes =
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '</Types>';
    const rels =
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>';
    const workbook =
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="Laju PDRB" sheetId="1" r:id="rId1"/></sheets></workbook>';
    const styles =
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<numFmts count="1"><numFmt numFmtId="164" formatCode="0.00"/></numFmts>'
        '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>'
        '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" applyNumberFormat="1"/></cellXfs></styleSheet>';
    const wbRels =
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '</Relationships>';
    final sheetXml =
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>$sheetRows</sheetData></worksheet>';

    final archive = Archive()
      ..addFile(
        ArchiveFile(
          '[Content_Types].xml',
          contentTypes.length,
          utf8.encode(contentTypes),
        ),
      )
      ..addFile(ArchiveFile('_rels/.rels', rels.length, utf8.encode(rels)))
      ..addFile(
        ArchiveFile('xl/workbook.xml', workbook.length, utf8.encode(workbook)),
      )
      ..addFile(
        ArchiveFile('xl/styles.xml', styles.length, utf8.encode(styles)),
      )
      ..addFile(
        ArchiveFile(
          'xl/_rels/workbook.xml.rels',
          wbRels.length,
          utf8.encode(wbRels),
        ),
      )
      ..addFile(
        ArchiveFile(
          'xl/worksheets/sheet1.xml',
          sheetXml.length,
          utf8.encode(sheetXml),
        ),
      );

    return Uint8List.fromList(ZipEncoder().encode(archive) ?? const <int>[]);
  }

  Uint8List _buildPdf(List<_RowData> rows, String title) {
    final cols = _visibleCols;
    if (cols.isEmpty) return Uint8List(0);

    const pageW = 842.0,
        pageH = 595.0,
        marginX = 24.0,
        topY = 562.0,
        bottomY = 32.0;
    const headerH = 24.0, rowH = 18.0, tableW = pageW - marginX * 2;
    final firstW = cols.first.valueIndex == null
        ? (tableW * 0.28).clamp(150.0, 240.0)
        : tableW / cols.length;
    final otherW = cols.length > 1
        ? (tableW - firstW) / (cols.length - 1)
        : 0.0;
    final widths = List.generate(
      cols.length,
      (i) => i == 0 ? firstW : otherW,
    );

    String esc(String s) => s
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');

    final pages = <String>[];
    var cursor = 0;
    while (cursor < rows.length || pages.isEmpty) {
      final s = StringBuffer()
        ..writeln('BT /F2 11 Tf $marginX $topY Td (${esc(title)}) Tj ET');
      final hTop = topY - 22, hBot = hTop - headerH;
      s.writeln(
        '0.051 0.278 0.631 rg $marginX $hBot $tableW $headerH re f 0.72 0.76 0.82 RG 0.5 w',
      );

      var x = marginX;
      for (var c = 0; c < cols.length; c++) {
        final w = widths[c];
        s.writeln(
          '$x $hBot $w $headerH re S 1 1 1 rg BT /F2 8.5 Tf ${x + 4} ${hBot + 8} Td (${esc(cols[c].label)}) Tj ET',
        );
        x += w;
      }

      var y = hBot;
      while (cursor < rows.length && y - rowH >= bottomY) {
        final r = rows[cursor];
        y -= rowH;
        s.writeln(
          cursor.isOdd
              ? '0.890 0.949 0.992 rg'
              : '0.961 0.980 1.000 rg',
        );
        s.writeln('$marginX $y $tableW $rowH re f 0.73 0.73 0.73 RG 0.4 w');
        var cx = marginX;
        for (var c = 0; c < cols.length; c++) {
          final w = widths[c], col = cols[c];
          final txt = _cellText(r, col, numFormat: col.valueIndex != null);
          final tx = col.valueIndex == null
              ? cx + 4
              : (cx + w - 4 - txt.length * 3.8).clamp(cx + 3, cx + w - 3);
          s.writeln(
            '$cx $y $w $rowH re S 0.07 0.09 0.12 rg BT ${r.isSummary ? '/F2' : '/F1'} 8 Tf $tx ${y + 5.2} Td (${esc(txt)}) Tj ET',
          );
          cx += w;
        }
        cursor++;
      }
      pages.add(s.toString());
      if (cursor >= rows.length) break;
    }

    final pdf = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    var id = 1;
    final catalog = id++, pagesObj = id++, f1 = id++, f2 = id++;
    final pageIds = <int>[], contentIds = <int>[];
    for (var i = 0; i < pages.length; i++) {
      pageIds.add(id++);
      contentIds.add(id++);
    }
    void add(int objId, String body) {
      offsets.add(pdf.length);
      pdf.write('$objId 0 obj\n$body\nendobj\n');
    }

    add(catalog, '<< /Type /Catalog /Pages $pagesObj 0 R >>');
    add(
      pagesObj,
      '<< /Type /Pages /Kids [${pageIds.map((e) => '$e 0 R').join(' ')}] /Count ${pageIds.length} >>',
    );
    add(f1, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
    add(f2, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');
    for (var i = 0; i < pages.length; i++) {
      add(
        pageIds[i],
        '<< /Type /Page /Parent $pagesObj 0 R /MediaBox [0 0 $pageW $pageH] /Resources << /Font << /F1 $f1 0 R /F2 $f2 0 R >> >> /Contents ${contentIds[i]} 0 R >>',
      );
      add(
        contentIds[i],
        '<< /Length ${pages[i].length} >>\nstream\n${pages[i]}\nendstream',
      );
    }
    final xref = pdf.length;
    pdf.write('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      pdf.write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf.write(
      'trailer\n<< /Size ${offsets.length} /Root $catalog 0 R >>\nstartxref\n$xref\n%%EOF',
    );
    return Uint8List.fromList(latin1.encode(pdf.toString()));
  }

  Future<void> _export(
    BuildContext context,
    _ExportFormat fmt,
    List<_RowData> rows,
    String baseName,
  ) async {
    final ext = switch (fmt) {
      _ExportFormat.xlsx => 'xlsx',
      _ExportFormat.csv => 'csv',
      _ExportFormat.doc => 'doc',
      _ExportFormat.pdf => 'pdf',
    };
    final fileName = '$baseName.$ext';
    final bytes = switch (fmt) {
      _ExportFormat.xlsx => _buildXlsx(rows),
      _ExportFormat.csv => _buildCsv(rows),
      _ExportFormat.doc => _buildDoc(rows, fileName),
      _ExportFormat.pdf => _buildPdf(rows, fileName),
    };
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  'Ekspor: $fileName',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const Divider(height: 18, thickness: 0.7),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                leading: const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFFE1F5FE),
                  child: Icon(
                    Icons.download_rounded,
                    color: _blue,
                    size: 22,
                  ),
                ),
                title: const Text(
                  'Simpan ke Penyimpanan HP',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: Color(0xFF1E293B),
                  ),
                ),
                subtitle: const Text(
                  'Simpan langsung ke folder Download',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _saveBytes(context, bytes, fileName);
                },
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                leading: const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFFE1F5FE),
                  child: Icon(Icons.share_rounded, color: _blue, size: 21),
                ),
                title: const Text(
                  'Kirim ke Google Drive, Email, dll.',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: Color(0xFF1E293B),
                  ),
                ),
                subtitle: const Text(
                  'Bagikan file melalui aplikasi lain',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final dir = await getTemporaryDirectory();
                  final file = File('${dir.path}/$fileName')
                    ..writeAsBytesSync(bytes, flush: true);
                  await SharePlus.instance.share(
                    ShareParams(files: [XFile(file.path)], subject: fileName),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveBytes(
    BuildContext context,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      Directory? dir;
      if (Platform.isAndroid) {
        if (!await Permission.storage.isGranted) {
          await Permission.storage.request();
        }
        final dl = Directory('/storage/emulated/0/Download');
        dir = await dl.exists() ? dl : await getExternalStorageDirectory();
      } else if (Platform.isIOS) {
        dir = await getApplicationDocumentsDirectory();
      } else {
        dir = await getDownloadsDirectory();
      }
      if (dir == null) throw Exception('Direktori tidak ditemukan');
      final path = '${dir.path}/$fileName';
      await File(path).writeAsBytes(bytes, flush: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tersimpan: $path'), backgroundColor: _blue),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _openColumnMenu(BuildContext context) {
    final box = _colBtnKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlay);

    showMenu<void>(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx - 170,
        pos.dy + box.size.height + 4,
        overlay.size.width - (pos.dx + box.size.width),
        0,
      ),
      items: [
        PopupMenuItem<void>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: StatefulBuilder(
            builder: (ctx, setMenu) => SizedBox(
              width: 250,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ..._cols.map(
                    (c) => ListTile(
                      dense: true,
                      leading: Checkbox(
                        value: c.visible,
                        activeColor: _blue,
                        onChanged: (v) {
                          if (v == false && _visibleCols.length <= 1) return;
                          setState(() => c.visible = v ?? true);
                          setMenu(() {});
                        },
                      ),
                      title: Text(c.label, style: const TextStyle(fontSize: 13)),
                      trailing: IconButton(
                        icon: Icon(
                          Icons.push_pin,
                          size: 16,
                          color: c.pinned ? _blue : Colors.grey.shade400,
                        ),
                        onPressed: () {
                          setState(() {
                            final next = !c.pinned;
                            for (final x in _cols) {
                              x.pinned = false;
                            }
                            c.pinned = next;
                          });
                          setMenu(() {});
                        },
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.refresh, size: 18),
                    title: const Text('Reset columns'),
                    onTap: () {
                      setState(() => _cols = _defaultCols());
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openExportMenu(
    BuildContext context,
    List<_RowData> rows,
    String baseName,
  ) {
    final box = _exportBtnKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlay);

    showMenu<_ExportFormat>(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx - 150,
        pos.dy + box.size.height + 4,
        overlay.size.width - (pos.dx + box.size.width),
        0,
      ),
      items: const [
        PopupMenuItem(value: _ExportFormat.xlsx, child: Text('Export Excel')),
        PopupMenuItem(value: _ExportFormat.csv, child: Text('Export CSV')),
        PopupMenuItem(value: _ExportFormat.doc, child: Text('Export Word')),
        PopupMenuItem(value: _ExportFormat.pdf, child: Text('Save PDF')),
      ],
    ).then((fmt) {
      if (fmt != null && context.mounted) _export(context, fmt, rows, baseName);
    });
  }

  Widget _headerCell(
    String text,
    double width,
    double height, {
    double fontSize = 12,
  }) => Container(
    width: width,
    height: height,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: _blue,
      border: Border(
        right: BorderSide(color: Colors.white24),
        bottom: BorderSide(color: Colors.white38),
      ),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: fontSize,
      ),
    ),
  );

  Widget _dataCell(_RowData r, _Col c, int i, {double height = 42}) => Container(
    width: c.width,
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    alignment: c.valueIndex == null
        ? Alignment.centerLeft
        : Alignment.centerRight,
    decoration: BoxDecoration(
      color: i.isOdd ? _rowOdd : _rowEven,
      border: const Border(
        right: BorderSide(color: Colors.black12, width: 0.5),
        bottom: BorderSide(color: Colors.black12, width: 0.5),
      ),
    ),
    child: Text(
      _cellText(r, c),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: r.isSummary ? FontWeight.bold : FontWeight.normal,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const groupH = 30.0, subH = 30.0, headH = groupH + subH, rowH = 42.0;

    return Scaffold(
      body: FutureBuilder<List<ModelLajuadhkTrwLu>>(
        future: _futureData,
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('Database Error'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 3));
          }

          final groups = _groupByYear(snap.data!);
          if (groups.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final page = _activePage.clamp(0, groups.length - 1);
          final current = groups[page];
          final baseName = current.year.isNotEmpty
              ? 'laju_pdrb_adhk_cc_trw_${current.year}'
              : 'laju_pdrb_adhk_cc_trw';

          final pinned = _cols.where((c) => c.visible && c.pinned).toList();
          final body = _cols.where((c) => c.visible && !c.pinned).toList();
          final pinnedW = pinned.fold<double>(0, (s, c) => s + c.width);
          final bodyW = body.fold<double>(0, (s, c) => s + c.width);

          final groupsHeader = <({String title, double width})>[];
          for (final c in body) {
            if (groupsHeader.isNotEmpty &&
                groupsHeader.last.title == c.groupLabel) {
              final last = groupsHeader.removeLast();
              groupsHeader.add((
                title: last.title,
                width: last.width + c.width,
              ));
            } else {
              groupsHeader.add((title: c.groupLabel, width: c.width));
            }
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    if (groups.length > 1) ...[
                      IconButton(
                        onPressed: page > 0
                            ? () => _pageController.previousPage(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                              )
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(current.year),
                      IconButton(
                        onPressed: page < groups.length - 1
                            ? () => _pageController.nextPage(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                              )
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                    const Spacer(),
                    IconButton(
                      key: _colBtnKey,
                      onPressed: () => _openColumnMenu(context),
                      icon: const Icon(Icons.view_column_outlined),
                    ),
                    IconButton(
                      key: _exportBtnKey,
                      onPressed: () =>
                          _openExportMenu(context, current.rows, baseName),
                      icon: const Icon(Icons.file_download_outlined),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: groups.length,
                  onPageChanged: (i) => setState(() => _activePage = i),
                  itemBuilder: (_, pIdx) {
                    final rows = groups[pIdx].rows;
                    final tableH = headH + rows.length * rowH;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: tableH,
                            child: Row(
                              children: [
                                if (pinned.isNotEmpty)
                                  SizedBox(
                                    width: pinnedW,
                                    child: Column(
                                      children: [
                                        Row(
                                          children: pinned
                                              .map(
                                                (c) => _headerCell(
                                                  'Lapangan Usaha',
                                                  c.width,
                                                  headH,
                                                ),
                                              )
                                              .toList(),
                                        ),
                                        Expanded(
                                          child: ListView.builder(
                                            controller: _pinnedScroll,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            itemCount: rows.length,
                                            itemBuilder: (_, i) => Row(
                                              children: pinned
                                                  .map(
                                                    (c) => _dataCell(
                                                      rows[i],
                                                      c,
                                                      i,
                                                      height: rowH,
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Expanded(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: SizedBox(
                                      width: bodyW,
                                      child: Column(
                                        children: [
                                          Row(
                                            children: groupsHeader
                                                .map(
                                                  (g) => _headerCell(
                                                    g.title,
                                                    g.width,
                                                    groupH,
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                          Row(
                                            children: body
                                                .map(
                                                  (c) => _headerCell(
                                                    c.label,
                                                    c.width,
                                                    subH,
                                                    fontSize: 11,
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                          Expanded(
                                            child: ListView.builder(
                                              controller: _bodyScroll,
                                              physics:
                                                  const NeverScrollableScrollPhysics(),
                                              itemCount: rows.length,
                                              itemBuilder: (_, i) => Row(
                                                children: body
                                                    .map(
                                                      (c) => _dataCell(
                                                        rows[i],
                                                        c,
                                                        i,
                                                        height: rowH,
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Keterangan:',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: _blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  '*   : Angka Sementara.\n'
                                  '** : Angka Sangat Sementara.',
                                  style: TextStyle(fontSize: 12),
                                ),
                                SizedBox(height: 2),
                                Text.rich(
                                  TextSpan(
                                    text: 'c-to-c: ',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                    children: [
                                      TextSpan(
                                        text:
                                            'Pertumbuhan jumlah kumulatif PDRB sampai dengan triwulan tertentu dibandingkan dengan jumlah kumulatif PDRB sampai triwulan tertentu tahun sebelumnya.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.black,
                                          fontWeight: FontWeight.normal,
                                        ),
                                      ),
                                    ],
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
              ),
            ],
          );
        },
      ),
    );
  }
}