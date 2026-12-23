// ignore_for_file: camel_case_types, prefer_doubleerpolation_to_compose_strings, non_constant_identifier_names, prefer_interpolation_to_compose_strings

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

// LAJU PDRB ADHK c-to-c 2022-2024

void main() => runApp(const MaterialApp(home: LajuadhkccLuTrwC()));

enum _ExportFormat { xlsx, csv, doc, pdf }

class _ColOption {
  final String id;
  final String label;
  final double widthFactor;
  bool visible = true;

  _ColOption({
    required this.id,
    required this.label,
    required this.widthFactor,
  });
}

Future<List<Data>> fetchData() async {
  final url = Uri.parse('https://bps-3301-asap.my.id/api/pdrb-trw-lapu17-laju');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    final cokk = jsonDecode(response.body) as Map<String, dynamic>;
    final list = (cokk['data'] as List? ?? const []);
    return list
        .map((item) => Data.fromJson(item as Map<String, dynamic>))
        .toList();
  }
  throw Exception('Unexpected error occured!');
}

class Data {
  final int id;
  final String sektor;
  final String cc_trw1;
  final String cc_trw2;
  final String cc_trw3;
  final String cc_trw4;
  final String cc_total;
  final String tahun;

  Data({
    required this.id,
    required this.sektor,
    required this.cc_trw1,
    required this.cc_trw2,
    required this.cc_trw3,
    required this.cc_trw4,
    required this.cc_total,
    required this.tahun,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    String s(String key) => json[key]?.toString() ?? '';
    return Data(
      id: int.tryParse(s('id')) ?? 0,
      sektor: s('sektor'),
      cc_trw1: s('cc_trw1'),
      cc_trw2: s('cc_trw2'),
      cc_trw3: s('cc_trw3'),
      cc_trw4: s('cc_trw4'),
      cc_total: s('cc_total'),
      tahun: s('tahun'),
    );
  }
}

class LajuadhkccLuTrwC extends StatefulWidget {
  const LajuadhkccLuTrwC({super.key});

  @override
  State<LajuadhkccLuTrwC> createState() => _LajuadhkccLuTrwCState();
}

class _LajuadhkccLuTrwCState extends State<LajuadhkccLuTrwC> {
  static const _blue = Color(0xFF0D47A1);
  static const _rowEven = Color(0xFFF5FAFF);
  static const _rowOdd = Color(0xFFE3F2FD);

  final GlobalKey _exportBtnKey = GlobalKey();
  final GlobalKey _colBtnKey = GlobalKey();
  final ScrollController _pinnedVertical = ScrollController();
  final ScrollController _bodyVertical = ScrollController();
  final ScrollController _headerHorizontal = ScrollController();
  final ScrollController _bodyHorizontal = ScrollController();

  late final Future<List<Data>> _futureData;
  List<Data> _latestRows = const [];
  bool _syncingV = false;
  bool _syncingH = false;

  late List<_ColOption> _cols;

  @override
  void initState() {
    super.initState();
    _cols = _defaultCols();
    _futureData = fetchData();
    _pinnedVertical.addListener(
      () => _syncScroll(_pinnedVertical, _bodyVertical, isVertical: true),
    );
    _bodyVertical.addListener(
      () => _syncScroll(_bodyVertical, _pinnedVertical, isVertical: true),
    );
    _headerHorizontal.addListener(
      () => _syncScroll(_headerHorizontal, _bodyHorizontal, isVertical: false),
    );
    _bodyHorizontal.addListener(
      () => _syncScroll(_bodyHorizontal, _headerHorizontal, isVertical: false),
    );
  }

  List<_ColOption> _defaultCols() {
    // Columns 2..5 (Trw 1..Trw 4) are wider; column 6 (Total) is 150% of column 5 (Trw 4).
    const trwFactor = 0.28;
    return [
      _ColOption(id: 'cc_trw1', label: 'Trw 1', widthFactor: trwFactor),
      _ColOption(id: 'cc_trw2', label: 'Trw 2', widthFactor: trwFactor),
      _ColOption(id: 'cc_trw3', label: 'Trw 3', widthFactor: trwFactor),
      _ColOption(id: 'cc_trw4', label: 'Trw 4', widthFactor: trwFactor),
      _ColOption(id: 'cc_total', label: 'Total', widthFactor: trwFactor * 1.5),
    ];
  }

  void _syncScroll(
    ScrollController src,
    ScrollController dst, {
    required bool isVertical,
  }) {
    if (isVertical) {
      if (_syncingV || !src.hasClients || !dst.hasClients) return;
      _syncingV = true;
      dst.jumpTo(src.offset.clamp(0.0, dst.position.maxScrollExtent));
      _syncingV = false;
    } else {
      if (_syncingH || !src.hasClients || !dst.hasClients) return;
      _syncingH = true;
      dst.jumpTo(src.offset.clamp(0.0, dst.position.maxScrollExtent));
      _syncingH = false;
    }
  }

  @override
  void dispose() {
    _pinnedVertical.dispose();
    _bodyVertical.dispose();
    _headerHorizontal.dispose();
    _bodyHorizontal.dispose();
    super.dispose();
  }

  List<_ColOption> get _visibleCols => _cols.where((c) => c.visible).toList();

  String _extractYearFromRow1(List<Data> rows) {
    if (rows.isEmpty) return '';
    final raw = rows.first.tahun.trim();
    return raw.length >= 4 ? raw.substring(0, 4) : raw;
  }

  String _valueForCol(Data row, String colId) => switch (colId) {
    'cc_trw1' => row.cc_trw1,
    'cc_trw2' => row.cc_trw2,
    'cc_trw3' => row.cc_trw3,
    'cc_trw4' => row.cc_trw4,
    'cc_total' => row.cc_total,
    _ => '',
  };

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

  double? _tryNum(String raw) {
    var s = raw.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), '').trim();
    if (s.isEmpty) return null;

    final hasDot = s.contains('.');
    final hasComma = s.contains(',');

    if (hasDot && hasComma) {
      final lastDot = s.lastIndexOf('.');
      final lastComma = s.lastIndexOf(',');
      if (lastComma > lastDot) {
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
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
        s = s.replaceAll('.', '');
      }
    }

    s = s.replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(s);
  }

  String _formatNumOrRaw(String raw) {
    final parsed = _tryNum(raw);
    return parsed != null ? parsed.toStringAsFixed(2) : raw;
  }

  List<Data> _tableRows(List<Data> raw) {
    if (raw.length >= 18) return raw.sublist(0, 18);
    return raw;
  }

  Uint8List _buildCsv(List<Data> rows) {
    final cols = _visibleCols;
    final headers = ['Sektor', ...cols.map((c) => c.label)];
    final sb = StringBuffer()..writeln(headers.map(_csvEsc).join(','));
    for (final r in rows) {
      final line = [
        r.sektor,
        ...cols.map((c) => _formatNumOrRaw(_valueForCol(r, c.id))),
      ];
      sb.writeln(line.map(_csvEsc).join(','));
    }
    return Uint8List.fromList(utf8.encode('\uFEFF$sb'));
  }

  Uint8List _buildDoc(List<Data> rows, String title) {
    final cols = _visibleCols;
    final headers = ['Sektor', ...cols.map((c) => c.label)];
    final th = headers
        .map(
          (h) =>
              '<th style="background:#0D47A1;color:#fff;padding:6px;">${_xmlEsc(h)}</th>',
        )
        .join();
    final tr = rows.map((r) {
      final isSummary = r.sektor.toUpperCase().contains('PDRB');
      final fw = isSummary ? 'font-weight:bold;' : '';
      final vals = [
        r.sektor,
        ...cols.map((c) => _formatNumOrRaw(_valueForCol(r, c.id))),
      ];
      final td = vals
          .map(
            (v) =>
                '<td style="border:1px solid #bbb;padding:5px;$fw">${_xmlEsc(v)}</td>',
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

  Uint8List _buildXlsx(List<Data> rows) {
    final cols = _visibleCols;
    final headers = ['Sektor', ...cols.map((c) => c.label)];
    final sheetRows = StringBuffer();

    String rowXml(int rNum, List<String> cells) {
      final b = StringBuffer('<row r="$rNum">');
      for (var i = 0; i < cells.length; i++) {
        b.write(cells[i].replaceFirst('__R__', '${_colLetter(i)}$rNum'));
      }
      return (b..write('</row>')).toString();
    }

    sheetRows.write(
      rowXml(
        1,
        headers
            .map(
              (h) =>
                  '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(h)}</t></is></c>',
            )
            .toList(),
      ),
    );

    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      sheetRows.write(
        rowXml(i + 2, [
          '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(r.sektor)}</t></is></c>',
          ...cols.map((c) {
            final rawVal = _valueForCol(r, c.id);
            final numVal = _tryNum(rawVal);
            if (numVal == null) {
              return '<c r="__R__" t="inlineStr"><is><t>${_xmlEsc(rawVal)}</t></is></c>';
            }
            return '<c r="__R__" s="1"><v>${numVal.toStringAsFixed(2)}</v></c>';
          }),
        ]),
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
        '<sheets><sheet name="Laju PDRB LU" sheetId="1" r:id="rId1"/></sheets></workbook>';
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

  Uint8List _buildPdf(List<Data> rows, String title) {
    final cols = _visibleCols;
    final headers = ['Sektor', ...cols.map((c) => c.label)];
    const pageW = 842.0, pageH = 595.0, marginX = 24.0, topY = 562.0;
    const bottomY = 32.0, headerH = 24.0, rowH = 18.0;
    const tableW = pageW - marginX * 2;
    const firstW = 110.0;
    final otherW = cols.isEmpty ? 0.0 : (tableW - firstW) / cols.length;
    final widths = [firstW, ...List.filled(cols.length, otherW)];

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
      for (var c = 0; c < headers.length; c++) {
        final w = widths[c];
        s.writeln(
          '$x $hBot $w $headerH re S 1 1 1 rg BT /F2 8.5 Tf ${x + 4} ${hBot + 8} Td (${esc(headers[c])}) Tj ET',
        );
        x += w;
      }

      var y = hBot;
      while (cursor < rows.length && y - rowH >= bottomY) {
        final r = rows[cursor];
        y -= rowH;
        final isSummary = r.sektor.toUpperCase().contains('PDRB');
        final vals = [
          r.sektor,
          ...cols.map((c) => _formatNumOrRaw(_valueForCol(r, c.id))),
        ];
        s.writeln(
          cursor.isOdd
              ? '0.890 0.949 0.992 rg'
              : '0.961 0.980 1.000 rg',
        );
        s.writeln('$marginX $y $tableW $rowH re f 0.73 0.73 0.73 RG 0.4 w');
        var cx = marginX;
        for (var c = 0; c < vals.length; c++) {
          final w = widths[c];
          final txt = vals[c];
          final tx = c == 0
              ? cx + 4
              : (cx + w - 4 - txt.length * 3.8).clamp(cx + 3, cx + w - 3);
          s.writeln(
            '$cx $y $w $rowH re S 0.07 0.09 0.12 rg BT ${isSummary ? '/F2' : '/F1'} 8 Tf $tx ${y + 5.2} Td (${esc(txt)}) Tj ET',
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
              width: 220,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ..._cols.map(
                    (c) => CheckboxListTile(
                      dense: true,
                      value: c.visible,
                      activeColor: _blue,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(c.label, style: const TextStyle(fontSize: 13)),
                      onChanged: (v) {
                        if (v == false && _visibleCols.length <= 1) return;
                        setState(() => c.visible = v ?? true);
                        setMenu(() {});
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.refresh, size: 18, color: _blue),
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

  void _openExportMenu(BuildContext context) {
    if (_latestRows.isEmpty) return;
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
      if (fmt != null && context.mounted) {
        _export(context, fmt, _tableRows(_latestRows));
      }
    });
  }

  Future<void> _export(
    BuildContext context,
    _ExportFormat fmt,
    List<Data> rows,
  ) async {
    final year = _extractYearFromRow1(_latestRows);
    final baseName = year.isNotEmpty
        ? 'laju_pdrb_adhk_cc_lu_trw_$year'
        : 'laju_pdrb_adhk_cc_lu_trw';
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
                  child: Icon(Icons.download_rounded, color: _blue, size: 22),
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
                  _saveToInternalStorage(context, bytes, fileName);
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

  Future<void> _saveToInternalStorage(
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

  Widget _headerCell(String text, double width, double height) => Container(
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
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 13,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final headH = (screenHeight * 0.055).clamp(42.0, 56.0);
    final rowH = (screenHeight * 0.040).clamp(32.0, 44.0);
    final pinnedW = screenWidth * 0.24;

    return Scaffold(
      body: FutureBuilder<List<Data>>(
        future: _futureData,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            _latestRows = snapshot.data!;
            final rows = _tableRows(_latestRows);
            final visibleCols = _visibleCols;
            final bodyW = visibleCols.fold<double>(
              0,
              (sum, c) => sum + (screenWidth * c.widthFactor),
            );
            final tableH = headH + rows.length * rowH;

            return ListView(
              padding: const EdgeInsets.only(bottom: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        key: _colBtnKey,
                        tooltip: 'Pilih kolom',
                        onPressed: () => _openColumnMenu(context),
                        icon: const Icon(
                          Icons.view_column_outlined,
                          color: _blue,
                        ),
                      ),
                      IconButton(
                        key: _exportBtnKey,
                        tooltip: 'Ekspor / Simpan',
                        onPressed: () => _openExportMenu(context),
                        icon: const Icon(
                          Icons.file_download_outlined,
                          color: _blue,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: tableH,
                  child: Row(
                    children: [
                      SizedBox(
                        width: pinnedW,
                        child: Column(
                          children: [
                            _headerCell('Sektor', pinnedW, headH),
                            Expanded(
                              child: ListView.builder(
                                controller: _pinnedVertical,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: rows.length,
                                itemBuilder: (_, i) => Container(
                                  width: pinnedW,
                                  height: rowH,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: i.isOdd ? _rowOdd : _rowEven,
                                    border: const Border(
                                      right: BorderSide(
                                        color: Colors.grey,
                                        width: 1,
                                      ),
                                      bottom: BorderSide(
                                        color: Colors.black12,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    rows[i].sektor,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            SingleChildScrollView(
                              controller: _headerHorizontal,
                              scrollDirection: Axis.horizontal,
                              physics: const NeverScrollableScrollPhysics(),
                              child: Row(
                                children: visibleCols
                                    .map(
                                      (c) => _headerCell(
                                        c.label,
                                        screenWidth * c.widthFactor,
                                        headH,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _bodyHorizontal,
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(
                                  width: bodyW,
                                  child: ListView.builder(
                                    controller: _bodyVertical,
                                    itemCount: rows.length,
                                    itemBuilder: (_, i) {
                                      final r = rows[i];
                                      final isSummary = r.sektor
                                          .toUpperCase()
                                          .contains('PDRB');
                                      return Row(
                                        children: visibleCols.map((c) {
                                          final w = screenWidth * c.widthFactor;
                                          return Container(
                                            width: w,
                                            height: rowH,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            alignment: Alignment.centerRight,
                                            decoration: BoxDecoration(
                                              color: i.isOdd ? _rowOdd : _rowEven,
                                              border: const Border(
                                                right: BorderSide(
                                                  color: Colors.black12,
                                                  width: 0.5,
                                                ),
                                                bottom: BorderSide(
                                                  color: Colors.black12,
                                                  width: 0.5,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              _valueForCol(r, c.id),
                                              style: TextStyle(
                                                color: const Color.fromARGB(
                                                  255,
                                                  17,
                                                  17,
                                                  17,
                                                ),
                                                fontWeight: isSummary
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                fontSize: 12,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const CatatanWidget(),
              ],
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}

class CatatanWidget extends StatelessWidget {
  const CatatanWidget({super.key});
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return SizedBox(
      width: screenWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 3),
            alignment: Alignment.centerLeft,
            child: const Text(
              'Keterangan:',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF0D47A1),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
            alignment: Alignment.centerLeft,
            child: const Text(
              '*     : Angka Sementara.\n'
              '**   : Angka Sangat Sementara.',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
            alignment: Alignment.centerLeft,
            child: const Text.rich(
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
          ),
        ],
      ),
    );
  }
}