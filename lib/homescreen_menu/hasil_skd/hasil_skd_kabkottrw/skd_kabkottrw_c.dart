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

void main() => runApp(
  const MaterialApp(
    home: Scaffold(body: SafeArea(child: SkdkabkotTrwC())),
  ),
);

Future<List<Data>> fetchData() async {
  var url = Uri.parse('https://bps-3301-asap.my.id/api/skd-hasil');
  final response = await http.get(url);
  if (response.statusCode == 200) {
    var cokk = jsonDecode(response.body);
    return (cokk['data'] as List).map((data) => Data.fromJson(data)).toList();
  } else {
    throw Exception('Unexpected error occured!');
  }
}

class Data {
  final int id;
  final String wilayah;
  final String trw1n3_ipkp;
  final String trw1n3_ipak;
  final String trw2n3_ipkp;
  final String trw2n3_ipak;
  final String trw3n3_ipkp;
  final String trw3n3_ipak;
  final String trw4n3_ipkp;
  final String trw4n3_ipak;
  final String tahun;
  final String created_at;
  final String updated_at;

  Data({
    required this.id,
    required this.wilayah,
    required this.trw1n3_ipkp,
    required this.trw1n3_ipak,
    required this.trw2n3_ipkp,
    required this.trw2n3_ipak,
    required this.trw3n3_ipkp,
    required this.trw3n3_ipak,
    required this.trw4n3_ipkp,
    required this.trw4n3_ipak,
    required this.tahun,
    required this.created_at,
    required this.updated_at,
  });

  factory Data.fromJson(Map<String, dynamic> json) {
    String s(String key) => json[key]?.toString() ?? '';
    return Data(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      wilayah: s('wilayah'),
      trw1n3_ipkp: s('trw1n3_ipkp'),
      trw1n3_ipak: s('trw1n3_ipak'),
      trw2n3_ipkp: s('trw2n3_ipkp'),
      trw2n3_ipak: s('trw2n3_ipak'),
      trw3n3_ipkp: s('trw3n3_ipkp'),
      trw3n3_ipak: s('trw3n3_ipak'),
      trw4n3_ipkp: s('trw4n3_ipkp'),
      trw4n3_ipak: s('trw4n3_ipak'),
      tahun: s('tahun'),
      created_at: s('created_at'),
      updated_at: s('updated_at'),
    );
  }
}

enum _ExportFormat { xlsx, csv, doc, pdf }

class _ColumnConfig {
  final String id;
  final String label;
  final int quarter; // 0 = fixed wilayah, 1..4 = Triwulan 1..4
  final int? valueIndex; // null for wilayah, 0..7 for metric values
  final double width;
  bool visible;
  bool pinned;

  _ColumnConfig({
    required this.id,
    required this.label,
    required this.quarter,
    required this.valueIndex,
    required this.width,
    this.visible = true,
    this.pinned = false,
  });
}

class _SkdTrwRow {
  final String kabkota;
  final List<String> values;
  final bool isSummary;

  const _SkdTrwRow({
    required this.kabkota,
    required this.values,
    this.isSummary = false,
  });
}

class SkdkabkotTrwC extends StatefulWidget {
  const SkdkabkotTrwC({super.key});

  @override
  State<SkdkabkotTrwC> createState() => _SkdkabkotTrwCState();
}

class _SkdkabkotTrwCState extends State<SkdkabkotTrwC> {
  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _rowEven = Color(0xFFF5FAFF);
  static const Color _rowOdd = Color(0xFFE3F2FD);

  static const List<String> _wilayahCodes = [
    '01',
    '02',
    '03',
    '04',
    '05',
    '06',
    '07',
    '08',
    '09',
    '10',
    '11',
    '12',
    '13',
    '14',
    '15',
    '16',
    '17',
    '18',
    '19',
    '20',
    '21',
    '22',
    '23',
    '24',
    '25',
    '26',
    '27',
    '28',
    '29',
    '71',
    '72',
    '73',
    '74',
    '75',
    '76',
  ];

  late final Future<List<Data>> _futureData;
  final ScrollController _pinnedVertical = ScrollController();
  final ScrollController _scrollableVertical = ScrollController();
  bool _syncingScroll = false;

  late List<_ColumnConfig> _columns;

  @override
  void initState() {
    super.initState();
    _columns = _defaultColumns();
    _futureData = fetchData();
    _pinnedVertical.addListener(
      () => _syncVertical(_pinnedVertical, _scrollableVertical),
    );
    _scrollableVertical.addListener(
      () => _syncVertical(_scrollableVertical, _pinnedVertical),
    );
  }

  List<_ColumnConfig> _defaultColumns() => [
    _ColumnConfig(
      id: 'kabkota',
      label: 'Kabupaten/Kota',
      quarter: 0,
      valueIndex: null,
      width: 148,
      visible: true,
      pinned: true,
    ),
    _ColumnConfig(
      id: 'trw1_ipkp',
      label: 'IPKP trw 1',
      quarter: 1,
      valueIndex: 0,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw1_ipak',
      label: 'IPAK trw 1',
      quarter: 1,
      valueIndex: 1,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw2_ipkp',
      label: 'IPKP trw 2',
      quarter: 2,
      valueIndex: 2,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw2_ipak',
      label: 'IPAK trw 2',
      quarter: 2,
      valueIndex: 3,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw3_ipkp',
      label: 'IPKP trw 3',
      quarter: 3,
      valueIndex: 4,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw3_ipak',
      label: 'IPAK trw 3',
      quarter: 3,
      valueIndex: 5,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw4_ipkp',
      label: 'IPKP trw 4',
      quarter: 4,
      valueIndex: 6,
      width: 104,
    ),
    _ColumnConfig(
      id: 'trw4_ipak',
      label: 'IPAK trw 4',
      quarter: 4,
      valueIndex: 7,
      width: 104,
    ),
  ];

  void _syncVertical(ScrollController source, ScrollController target) {
    if (_syncingScroll || !source.hasClients || !target.hasClients) return;
    _syncingScroll = true;
    target.jumpTo(source.offset.clamp(0.0, target.position.maxScrollExtent));
    _syncingScroll = false;
  }

  @override
  void dispose() {
    _pinnedVertical.dispose();
    _scrollableVertical.dispose();
    super.dispose();
  }

  String _extractYear(List<Data> rawList) {
    if (rawList.isEmpty) return '';
    final rawTahun = rawList.first.tahun.trim();
    if (rawTahun.length >= 9) {
      return rawTahun.substring(5, 9);
    }
    return rawTahun;
  }

  String _formatWilayahWithCode(String wilayah, int index) {
    final clean = wilayah.trim();
    if (clean.isEmpty) return '';
    if (RegExp(r'^\d{2}\.\s*').hasMatch(clean)) return clean;
    if (index < _wilayahCodes.length) {
      return '${_wilayahCodes[index]}. $clean';
    }
    return clean;
  }

  List<_SkdTrwRow> _mapRows(List<Data> rawList) {
    return List.generate(rawList.length, (i) {
      final d = rawList[i];
      final label = _formatWilayahWithCode(d.wilayah, i);
      final isSummary =
          i == 35 || d.wilayah.toLowerCase().contains('jawa tengah');
      return _SkdTrwRow(
        kabkota: label,
        isSummary: isSummary,
        values: [
          d.trw1n3_ipkp,
          d.trw1n3_ipak,
          d.trw2n3_ipkp,
          d.trw2n3_ipak,
          d.trw3n3_ipkp,
          d.trw3n3_ipak,
          d.trw4n3_ipkp,
          d.trw4n3_ipak,
        ],
      );
    });
  }

  double _parseMetric(String raw) {
    final cleaned = raw
        .replaceAll(',', '.')
        .replaceAll(RegExp(r'[^0-9.-]'), '')
        .trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  String _fmt2(String raw) => _parseMetric(raw).toStringAsFixed(2);

  String _csvEscape(String value) {
    final needsQuote =
        value.contains(',') || value.contains('"') || value.contains('\n');
    if (!needsQuote) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  String _xmlEscape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  String _colLetter(int index) {
    var n = index;
    var out = '';
    while (n >= 0) {
      out = String.fromCharCode(65 + (n % 26)) + out;
      n = (n ~/ 26) - 1;
    }
    return out;
  }

  List<_ColumnConfig> get _activeExportCols =>
      _columns.where((c) => c.visible).toList();

  String _cellValueForRow(
    _SkdTrwRow row,
    _ColumnConfig col, {
    bool formatNum = false,
  }) {
    if (col.valueIndex == null) return row.kabkota;
    final raw = row.values[col.valueIndex!];
    return formatNum ? _fmt2(raw) : raw;
  }

  Uint8List _buildCsvBytes(List<_SkdTrwRow> rows) {
    final cols = _activeExportCols;
    final sb = StringBuffer();
    sb.writeln(cols.map((c) => _csvEscape(c.label)).join(','));
    for (final r in rows) {
      final line = cols.map(
        (c) =>
            _csvEscape(_cellValueForRow(r, c, formatNum: c.valueIndex != null)),
      );
      sb.writeln(line.join(','));
    }
    return Uint8List.fromList(utf8.encode('\uFEFF${sb.toString()}'));
  }

  Uint8List _buildDocBytes(List<_SkdTrwRow> rows, String title) {
    final cols = _activeExportCols;
    final headerCells = cols
        .map(
          (c) =>
              '<th style="background:#0D47A1;color:#fff;padding:6px;">${_xmlEscape(c.label)}</th>',
        )
        .join();
    final bodyRows = rows.map((r) {
      final weight = r.isSummary ? 'font-weight:bold;' : '';
      final cells = cols
          .map(
            (c) =>
                '<td style="border:1px solid #bbb;padding:5px;$weight">${_xmlEscape(_cellValueForRow(r, c, formatNum: c.valueIndex != null))}</td>',
          )
          .join();
      return '<tr>$cells</tr>';
    }).join();

    final html =
        '''
<!DOCTYPE html>
<html><head><meta charset="utf-8"></head><body>
<h3>${_xmlEscape(title)}</h3>
<table border="1" cellspacing="0" cellpadding="4">
<thead><tr>$headerCells</tr></thead>
<tbody>$bodyRows</tbody>
</table>
</body></html>''';
    return Uint8List.fromList(utf8.encode(html));
  }

  Uint8List _buildPdfBytes(List<_SkdTrwRow> rows, String title) {
    final cols = _activeExportCols;
    if (cols.isEmpty) return Uint8List(0);

    const double pageW = 842;
    const double pageH = 595;
    const double marginX = 24;
    const double topY = 562;
    const double bottomY = 32;
    const double titleH = 22;
    const double headerH = 24;
    const double rowH = 15;
    const double tableW = pageW - marginX * 2;

    final firstColW = cols.first.valueIndex == null
        ? (cols.length == 1 ? tableW : (tableW * 0.28).clamp(140.0, 220.0))
        : tableW / cols.length;
    final remCols = cols.length - 1;
    final otherColW = remCols > 0 ? (tableW - firstColW) / remCols : 0.0;
    final colWidths = List<double>.generate(
      cols.length,
      (i) => i == 0 ? firstColW : otherColW,
    );

    String pdfEscape(String raw) {
      final cleaned = raw
          .replaceAll('–', '-')
          .replaceAll('—', '-')
          .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ');
      return cleaned
          .replaceAll('\\', '\\\\')
          .replaceAll('(', '\\(')
          .replaceAll(')', '\\)');
    }

    String fitText(String text, double width, double fontSize) {
      final maxChars = ((width - 8) / (fontSize * 0.52)).floor().clamp(1, 200);
      if (text.length <= maxChars) return text;
      if (maxChars <= 3) return text.substring(0, maxChars);
      return '${text.substring(0, maxChars - 3)}...';
    }

    final pageStreams = <String>[];
    var rowCursor = 0;

    while (rowCursor < rows.length || pageStreams.isEmpty) {
      final s = StringBuffer();

      // Title
      s.writeln('BT /F2 11 Tf $marginX $topY Td (${pdfEscape(title)}) Tj ET');

      final headerTop = topY - titleH;
      final headerBottom = headerTop - headerH;

      // Header background (#0D47A1)
      s.writeln('0.051 0.278 0.631 rg');
      s.writeln('$marginX $headerBottom $tableW $headerH re f');

      // Header borders & labels
      s.writeln('0.72 0.76 0.82 RG 0.5 w');
      var x = marginX;
      for (var c = 0; c < cols.length; c++) {
        final w = colWidths[c];
        s.writeln('$x $headerBottom $w $headerH re S');
        final label = fitText(cols[c].label, w, 8.5);
        final textY = headerBottom + 8;
        s.writeln(
          '1 1 1 rg BT /F2 8.5 Tf ${x + 4} $textY Td (${pdfEscape(label)}) Tj ET',
        );
        x += w;
      }

      var y = headerBottom;
      while (rowCursor < rows.length && y - rowH >= bottomY) {
        final r = rows[rowCursor];
        y -= rowH;

        // Alternating row fill matching DOC/UI palette (#F5FAFF / #E3F2FD)
        if (rowCursor.isOdd) {
          s.writeln('0.890 0.949 0.992 rg');
        } else {
          s.writeln('0.961 0.980 1.000 rg');
        }
        s.writeln('$marginX $y $tableW $rowH re f');

        // Cell borders & values
        s.writeln('0.73 0.73 0.73 RG 0.4 w');
        final fontName = r.isSummary ? '/F2' : '/F1';
        var cx = marginX;
        for (var c = 0; c < cols.length; c++) {
          final w = colWidths[c];
          final col = cols[c];
          s.writeln('$cx $y $w $rowH re S');

          final rawVal = _cellValueForRow(
            r,
            col,
            formatNum: col.valueIndex != null,
          );
          final text = fitText(rawVal, w, 8);
          final isTextCol = col.valueIndex == null;
          final tx = isTextCol
              ? cx + 4
              : (cx + w - 4 - (text.length * 8 * 0.48)).clamp(
                  cx + 3,
                  cx + w - 3,
                );
          s.writeln(
            '0.07 0.09 0.12 rg BT $fontName 8 Tf $tx ${y + 4.2} Td (${pdfEscape(text)}) Tj ET',
          );
          cx += w;
        }

        rowCursor++;
      }

      pageStreams.add(s.toString());
      if (rowCursor >= rows.length) break;
    }

    final pdf = StringBuffer();
    pdf.write('%PDF-1.4\n');
    final offsets = <int>[0];
    var nextId = 1;

    final catalogId = nextId++;
    final pagesId = nextId++;
    final fontRegularId = nextId++;
    final fontBoldId = nextId++;

    final pageIds = <int>[];
    final contentIds = <int>[];
    for (var i = 0; i < pageStreams.length; i++) {
      pageIds.add(nextId++);
      contentIds.add(nextId++);
    }

    void addObj(int id, String body) {
      offsets.add(pdf.length);
      pdf.write('$id 0 obj\n$body\nendobj\n');
    }

    addObj(catalogId, '<< /Type /Catalog /Pages $pagesId 0 R >>');
    addObj(
      pagesId,
      '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] '
      '/Count ${pageIds.length} >>',
    );
    addObj(
      fontRegularId,
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    );
    addObj(
      fontBoldId,
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>',
    );

    for (var i = 0; i < pageStreams.length; i++) {
      final stream = pageStreams[i];
      addObj(
        pageIds[i],
        '<< /Type /Page /Parent $pagesId 0 R /MediaBox [0 0 $pageW $pageH] '
        '/Resources << /Font << /F1 $fontRegularId 0 R /F2 $fontBoldId 0 R >> >> '
        '/Contents ${contentIds[i]} 0 R >>',
      );
      addObj(
        contentIds[i],
        '<< /Length ${stream.length} >>\nstream\n$stream\nendstream',
      );
    }

    final xrefPos = pdf.length;
    pdf.write('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      pdf.write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf.write(
      'trailer\n<< /Size ${offsets.length} /Root $catalogId 0 R >>\nstartxref\n$xrefPos\n%%EOF',
    );
    return Uint8List.fromList(latin1.encode(pdf.toString()));
  }

  Uint8List _buildXlsxBytes(List<_SkdTrwRow> rows) {
    final cols = _activeExportCols;
    final sheetRows = StringBuffer();

    final r1 = StringBuffer('<row r="1">');
    for (var i = 0; i < cols.length; i++) {
      final col = _colLetter(i);
      final title = cols[i].quarter == 0
          ? cols[i].label
          : 'Triwulan ${cols[i].quarter}';
      r1.write(
        '<c r="${col}1" t="inlineStr"><is><t>${_xmlEscape(title)}</t></is></c>',
      );
    }
    r1.write('</row>');
    sheetRows.write(r1.toString());

    final r2 = StringBuffer('<row r="2">');
    for (var i = 0; i < cols.length; i++) {
      final col = _colLetter(i);
      r2.write(
        '<c r="${col}2" t="inlineStr"><is><t>${_xmlEscape(cols[i].label)}</t></is></c>',
      );
    }
    r2.write('</row>');
    sheetRows.write(r2.toString());

    for (var i = 0; i < rows.length; i++) {
      final rNum = i + 3;
      final row = rows[i];
      final sb = StringBuffer('<row r="$rNum">');
      for (var c = 0; c < cols.length; c++) {
        final col = _colLetter(c);
        final cfg = cols[c];
        if (cfg.valueIndex == null) {
          sb.write(
            '<c r="$col$rNum" t="inlineStr"><is><t>${_xmlEscape(row.kabkota)}</t></is></c>',
          );
        } else {
          final numVal = _parseMetric(
            row.values[cfg.valueIndex!],
          ).toStringAsFixed(2);
          sb.write('<c r="$col$rNum" s="1"><v>$numVal</v></c>');
        }
      }
      sb.write('</row>');
      sheetRows.write(sb.toString());
    }

    const contentTypes = '''<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>''';

    const rels = '''<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';

    const workbook = '''<?xml version="1.0" encoding="UTF-8"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets><sheet name="SKD Triwulan" sheetId="1" r:id="rId1"/></sheets>
</workbook>''';

    const styles = '''<?xml version="1.0" encoding="UTF-8"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <numFmts count="1">
    <numFmt numFmtId="164" formatCode="0.00"/>
  </numFmts>
  <cellXfs count="2">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
    <xf numFmtId="164" fontId="0" fillId="0" borderId="0" applyNumberFormat="1"/>
  </cellXfs>
</styleSheet>''';

    const wbRels = '''<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';

    final sheetXml =
        '''<?xml version="1.0" encoding="UTF-8"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>$sheetRows</sheetData>
</worksheet>''';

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

    final zipped = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipped ?? const <int>[]);
  }

  Future<void> _onExportSelected(
    BuildContext context,
    _ExportFormat format,
    List<_SkdTrwRow> rows,
    String baseName,
  ) async {
    final ext = switch (format) {
      _ExportFormat.xlsx => 'xlsx',
      _ExportFormat.csv => 'csv',
      _ExportFormat.doc => 'doc',
      _ExportFormat.pdf => 'pdf',
    };
    final fileName = '$baseName.$ext';
    final bytes = switch (format) {
      _ExportFormat.xlsx => _buildXlsxBytes(rows),
      _ExportFormat.csv => _buildCsvBytes(rows),
      _ExportFormat.doc => _buildDocBytes(rows, fileName),
      _ExportFormat.pdf => _buildPdfBytes(rows, fileName),
    };
    await _showExportDestinationSheet(context, bytes, fileName);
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
        targetDir = await downloadDir.exists()
            ? downloadDir
            : await getExternalStorageDirectory();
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

  void _openColumnMenu(BuildContext context, GlobalKey anchorKey) {
    final box = anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;

    final offset = box.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = RelativeRect.fromLTRB(
      offset.dx - 170,
      offset.dy + box.size.height + 4,
      overlay.size.width - (offset.dx + box.size.width),
      0,
    );

    showMenu<void>(
      context: context,
      position: rect,
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem<void>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: StatefulBuilder(
            builder: (ctx, setMenuState) {
              return SizedBox(
                width: 265,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: _columns.length,
                        itemBuilder: (_, idx) {
                          final col = _columns[idx];
                          final visibleCount = _columns
                              .where((c) => c.visible)
                              .length;
                          return InkWell(
                            onTap: () {
                              if (col.visible && visibleCount <= 1) return;
                              setState(() => col.visible = !col.visible);
                              setMenuState(() {});
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: col.visible,
                                      activeColor: _bluePrimary,
                                      onChanged: (v) {
                                        if (v == false && visibleCount <= 1) {
                                          return;
                                        }
                                        setState(() => col.visible = v ?? true);
                                        setMenuState(() {});
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      col.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF1E293B),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      setState(() {
                                        final next = !col.pinned;
                                        for (final c in _columns) {
                                          c.pinned = false;
                                        }
                                        col.pinned = next;
                                      });
                                      setMenuState(() {});
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.push_pin,
                                        size: 16,
                                        color: col.pinned
                                            ? const Color(0xFF64748B)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    InkWell(
                      onTap: () {
                        setState(() => _columns = _defaultColumns());
                        Navigator.pop(ctx);
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.refresh,
                              size: 17,
                              color: Color(0xFF334155),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Reset columns',
                              style: TextStyle(
                                color: Color(0xFF1E293B),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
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
  }

  void _openExportMenu(
    BuildContext context,
    GlobalKey anchorKey,
    List<_SkdTrwRow> rows,
    String baseName,
  ) {
    final box = anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;

    final offset = box.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = RelativeRect.fromLTRB(
      offset.dx - 150,
      offset.dy + box.size.height + 4,
      overlay.size.width - (offset.dx + box.size.width),
      0,
    );

    showMenu<_ExportFormat>(
      context: context,
      position: rect,
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: const [
        PopupMenuItem(
          value: _ExportFormat.xlsx,
          child: Row(
            children: [
              Icon(Icons.table_chart, size: 19, color: Color(0xFF1E7E34)),
              SizedBox(width: 12),
              Text('Export Excel', style: TextStyle(fontSize: 13.5)),
            ],
          ),
        ),
        PopupMenuItem(
          value: _ExportFormat.csv,
          child: Row(
            children: [
              Icon(Icons.grid_on, size: 19, color: Color(0xFF0F766E)),
              SizedBox(width: 12),
              Text('Export CSV', style: TextStyle(fontSize: 13.5)),
            ],
          ),
        ),
        PopupMenuItem(
          value: _ExportFormat.doc,
          child: Row(
            children: [
              Icon(Icons.description, size: 19, color: Color(0xFF1D4ED8)),
              SizedBox(width: 12),
              Text('Export Word', style: TextStyle(fontSize: 13.5)),
            ],
          ),
        ),
        PopupMenuItem(
          value: _ExportFormat.pdf,
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf, size: 19, color: Color(0xFFDC2626)),
              SizedBox(width: 12),
              Text('Save PDF', style: TextStyle(fontSize: 13.5)),
            ],
          ),
        ),
      ],
    ).then((fmt) {
      if (fmt != null && context.mounted) {
        _onExportSelected(context, fmt, rows, baseName);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const double groupHeaderHeight = 30;
    const double subHeaderHeight = 30;
    const double headerTotalHeight = groupHeaderHeight + subHeaderHeight;
    const double rowHeight = 34;

    final colBtnKey = GlobalKey();
    final exportBtnKey = GlobalKey();

    return FutureBuilder<List<Data>>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 3));
        }

        final rawList = snapshot.data ?? const <Data>[];
        if (rawList.isEmpty) {
          return const Center(child: Text('Data tidak tersedia.'));
        }

        final rows = _mapRows(rawList);
        final year = _extractYear(rawList);
        final baseName = year.isNotEmpty
            ? 'skd_triwulanan_kabkot_$year'
            : 'skd_triwulanan_kabkot';

        final pinnedCols = _columns
            .where((c) => c.visible && c.pinned)
            .toList();
        final scrollableCols = _columns
            .where((c) => c.visible && !c.pinned)
            .toList();

        final pinnedWidth = pinnedCols.fold<double>(
          0,
          (sum, c) => sum + c.width,
        );
        final scrollableWidth = scrollableCols.fold<double>(
          0,
          (sum, c) => sum + c.width,
        );

        final quarterGroups = <({int quarter, double width})>[];
        for (final col in scrollableCols) {
          if (quarterGroups.isNotEmpty &&
              quarterGroups.last.quarter == col.quarter) {
            final last = quarterGroups.removeLast();
            quarterGroups.add((
              quarter: last.quarter,
              width: last.width + col.width,
            ));
          } else {
            quarterGroups.add((quarter: col.quarter, width: col.width));
          }
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      key: colBtnKey,
                      tooltip: 'Atur kolom',
                      onPressed: () => _openColumnMenu(context, colBtnKey),
                      icon: const Icon(
                        Icons.view_column_outlined,
                        color: Color(0xFF334155),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      key: exportBtnKey,
                      tooltip: 'Ekspor / Simpan',
                      onPressed: () => _openExportMenu(
                        context,
                        exportBtnKey,
                        rows,
                        baseName,
                      ),
                      icon: const Icon(
                        Icons.file_download_outlined,
                        color: Color(0xFF334155),
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    if (pinnedCols.isNotEmpty)
                      SizedBox(
                        width: pinnedWidth,
                        child: Column(
                          children: [
                            SizedBox(
                              height: headerTotalHeight,
                              child: Row(
                                children: pinnedCols.map((col) {
                                  final title =
                                      col.id == 'kabkota' && year.isNotEmpty
                                      ? 'Kabupaten/\nKota ($year)'
                                      : col.label;
                                  return Container(
                                    width: col.width,
                                    height: headerTotalHeight,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: _bluePrimary,
                                      border: Border(
                                        right: BorderSide(
                                          color: Colors.white24,
                                        ),
                                        bottom: BorderSide(
                                          color: Colors.white38,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      title,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            Expanded(
                              child: ListView.builder(
                                controller: _pinnedVertical,
                                itemCount: rows.length,
                                itemBuilder: (context, i) {
                                  final r = rows[i];
                                  return Row(
                                    children: pinnedCols.map((col) {
                                      return Container(
                                        width: col.width,
                                        height: rowHeight,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        alignment: col.valueIndex == null
                                            ? Alignment.centerLeft
                                            : Alignment.center,
                                        decoration: BoxDecoration(
                                          color: i.isOdd ? _rowOdd : _rowEven,
                                          border: const Border(
                                            right: BorderSide(
                                              color: Colors.grey,
                                              width: 0.6,
                                            ),
                                            bottom: BorderSide(
                                              color: Colors.black12,
                                              width: 0.5,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          _cellValueForRow(r, col),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: r.isSummary
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: scrollableWidth,
                          child: Column(
                            children: [
                              SizedBox(
                                height: groupHeaderHeight,
                                child: Row(
                                  children: quarterGroups.map((g) {
                                    return Container(
                                      width: g.width,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: _bluePrimary,
                                        border: Border(
                                          right: BorderSide(
                                            color: Colors.white30,
                                          ),
                                          bottom: BorderSide(
                                            color: Colors.white24,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        g.quarter == 0
                                            ? 'Kabupaten/Kota'
                                            : 'Triwulan ${g.quarter}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              SizedBox(
                                height: subHeaderHeight,
                                child: Row(
                                  children: scrollableCols.map((col) {
                                    return Container(
                                      width: col.width,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: _bluePrimary,
                                        border: Border(
                                          right: BorderSide(
                                            color: Colors.white24,
                                          ),
                                          bottom: BorderSide(
                                            color: Colors.white38,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        col.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              Expanded(
                                child: ListView.builder(
                                  controller: _scrollableVertical,
                                  itemCount: rows.length,
                                  itemBuilder: (context, i) {
                                    final r = rows[i];
                                    return Row(
                                      children: scrollableCols.map((col) {
                                        return Container(
                                          width: col.width,
                                          height: rowHeight,
                                          alignment: col.valueIndex == null
                                              ? Alignment.centerLeft
                                              : Alignment.center,
                                          padding: col.valueIndex == null
                                              ? const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                )
                                              : EdgeInsets.zero,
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
                                            _cellValueForRow(r, col),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: r.isSummary
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    );
                                  },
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
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: CatatanWidget(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class CatatanWidget extends StatelessWidget {
  const CatatanWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: 'Sumber: ',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            children: [
              TextSpan(
                text: 'Survei Kebutuhan Data (SKD)',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Keterangan:',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF0D47A1),
            fontWeight: FontWeight.bold,
          ),
        ),
        RichText(
          text: const TextSpan(
            text: 'IPKP: ',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            children: [
              TextSpan(
                text:
                    'Indeks Persepsi Kualitas Pelayanan, diperoleh dari SKD triwulanan yang dilakukan terhadap pengguna layanan PST (Pelayanan Statistik Terpadu).',
                style: TextStyle(fontWeight: FontWeight.normal, fontSize: 11.5),
              ),
            ],
          ),
        ),
        RichText(
          text: const TextSpan(
            text: 'IPAK: ',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            children: [
              TextSpan(
                text:
                    'Indeks Persepsi Anti Korupsi, diperoleh dari SKD triwulanan yang dilakukan terhadap pengguna layanan PST (Pelayanan Statistik Terpadu).',
                style: TextStyle(fontWeight: FontWeight.normal, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
