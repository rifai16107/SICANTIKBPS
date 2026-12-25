// ignore_for_file: camel_case_types, prefer_interpolation_to_compose_strings, non_constant_identifier_names

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/restAPI/repository_pendidikan_parsek.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

enum _Col {
  lk('Lk', true),
  pr('Pr', true),
  total('Lk+Pr', false);

  final String label;
  final bool isGender;
  const _Col(this.label, this.isGender);
}

enum _Fmt { xlsx, csv, doc, pdf }

class ParsekB extends StatefulWidget {
  const ParsekB({Key? key}) : super(key: key);

  @override
  State<ParsekB> createState() => _ParsekBState();
}

RepositoryParsek repositoryparsek = RepositoryParsek();

class _ParsekBState extends State<ParsekB> {
  static const _blueP = Color(0xFF0D47A1), _blueS = Color(0xFF1976D2);
  static const _even = Color(0xFFF5FAFF), _odd = Color(0xFFE3F2FD), _border = Color(0xFF90CAF9);

  final _hdrCtrl = ScrollController(), _bodyCtrl = ScrollController();
  final _colBtnKey = GlobalKey(), _expBtnKey = GlobalKey();
  late final Future<dynamic> _future = repositoryparsek.getData();

  bool _syncing = false, _showFirst = true, _pinFirst = true;
  Set<_Col> _visible = _Col.values.toSet();

  @override
  void initState() {
    super.initState();
    void link(ScrollController a, ScrollController b) => a.addListener(() {
          if (_syncing || !b.hasClients) return;
          _syncing = true;
          b.jumpTo(a.offset);
          _syncing = false;
        });
    link(_hdrCtrl, _bodyCtrl);
    link(_bodyCtrl, _hdrCtrl);
  }

  @override
  void dispose() {
    _hdrCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  double? _num(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.isFinite ? raw.toDouble() : null;
    var s = raw.toString().replaceAll('\u00A0', '').trim();
    if (s.isEmpty || const {'-', '–', '—', 'null'}.contains(s.toLowerCase())) return null;
    s = s.replaceAll(RegExp(r'\s+'), '');
    if (s.contains('.') && s.contains(',')) {
      s = s.lastIndexOf(',') > s.lastIndexOf('.') ? s.replaceAll('.', '').replaceAll(',', '.') : s.replaceAll(',', '');
    } else if (s.contains(',')) {
      final p = s.split(',');
      s = (p.length == 2 && p[1].length <= 3) ? '${p[0]}.${p[1]}' : s.replaceAll(',', '');
    } else if (s.contains('.')) {
      final p = s.split('.');
      if (p.length > 2 || (p.length == 2 && p[1].length == 3)) s = s.replaceAll('.', '');
    }
    return double.tryParse(s.replaceAll(RegExp(r'[^0-9.-]'), ''));
  }

  String _extractYear(List items) {
    if (items.isEmpty) return 'data';
    final raw = items[3]?.tahun?.toString().trim() ?? '';
    final match = RegExp(r'(19|20)\d{2}').firstMatch(raw);
    if (match != null) return match.group(0)!;
    final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    return cleaned.isEmpty ? 'data' : cleaned;
  }

  Map<String, Map<_Col, double?>> _group(List items) {
    final map = <String, Map<_Col, double?>>{};
    // Row 4..6 from API = index 3, 4, 5
    for (var i = 3; i < 6 && i < items.length; i++) {
      final it = items[i];
      final name = it.nama?.toString().trim() ?? '';
      if (name.isEmpty) continue;
      map[name] = {
        _Col.lk: _num(it.parsek_lk),
        _Col.pr: _num(it.parsek_pr),
        _Col.total: _num(it.parsek_total),
      };
    }
    return map;
  }

  Map<_Col, double> _calcTotal(Map<String, Map<_Col, double?>> grouped) {
    double lk = 0, pr = 0, total = 0;
    for (final row in grouped.values) {
      lk += row[_Col.lk] ?? 0;
      pr += row[_Col.pr] ?? 0;
      total += row[_Col.total] ?? 0;
    }
    return {_Col.lk: lk, _Col.pr: pr, _Col.total: total};
  }

  String _pdfEsc(String s) => s.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
  String _htmlEsc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

  Uint8List _exportBytes(_Fmt fmt, List<String> headers, List<List<String>> rows, String yearSuffix) {
    const foot = 'Sumber Data : Survei Sosial Ekonomi Nasional';
    const title = 'Partisipasi Sekolah';
    const groupTitle = 'Partisipasi Sekolah';
    final baseName = 'parsek_$yearSuffix';
    final activeCols = _Col.values.where(_visible.contains).toList();
    final activeCount = activeCols.length;

    if (fmt == _Fmt.csv) {
      final b = StringBuffer()
        ..writeln(headers.map((h) => '"${h.replaceAll('"', '""')}"').join(','))
        ..writeAll(rows.map((r) => '${r.map((c) => '"${c.replaceAll('"', '""')}"').join(',')}\n'))
        ..writeln('\n"$foot"');
      return _normalizeExportBytes(fmt, Uint8List.fromList(utf8.encode(b.toString())), '$baseName.csv');
    }

    if (fmt == _Fmt.doc) {
      final b = StringBuffer()
        ..writeln('<html><head><meta charset="utf-8"><style>')
        ..writeln('body{font-family:Arial,sans-serif;font-size:11pt;color:#111;}')
        ..writeln('h3{margin:0 0 10px 0;color:#0D47A1;}')
        ..writeln('table{border-collapse:collapse;width:100%;}')
        ..writeln('th,td{border:1px solid #90CAF9;padding:7px 10px;}')
        ..writeln('th.p{background:#0D47A1;color:#fff;text-align:center;}')
        ..writeln('th.s{background:#1976D2;color:#fff;text-align:center;}')
        ..writeln('td.lbl{text-align:left;} td.num{text-align:right;}')
        ..writeln('tr.even td{background:#F5FAFF;} tr.odd td{background:#E3F2FD;}')
        ..writeln('tr.total td{background:#BBDEFB;font-weight:bold;}')
        ..writeln('.foot{margin-top:8px;font-size:10pt;color:#222;}')
        ..writeln('</style></head><body>')
        ..writeln('<h3>$title</h3><table><thead><tr>');

      if (_showFirst) b.write('<th class="p" rowspan="2">Partisipasi Sekolah</th>');
      if (activeCount > 0) b.write('<th class="p" colspan="$activeCount">$groupTitle</th>');
      b.writeln('</tr><tr>');
      for (final c in activeCols) {
        b.write('<th class="p">${_htmlEsc(c.label)}</th>');
      }
      b.writeln('</tr></thead><tbody>');

      for (var i = 0; i < rows.length; i++) {
        final isTotal = i == rows.length - 1;
        final cls = isTotal ? 'total' : (i.isEven ? 'even' : 'odd');
        b.write('<tr class="$cls">');
        for (var j = 0; j < rows[i].length; j++) {
          final isLbl = _showFirst && j == 0;
          b.write('<td class="${isLbl ? 'lbl' : 'num'}">${_htmlEsc(rows[i][j])}</td>');
        }
        b.writeln('</tr>');
      }
      b.writeln('</tbody></table>');
      b.writeln('<div class="foot">${_htmlEsc(foot)}</div>');
      b.writeln('</body></html>');
      return _normalizeExportBytes(fmt, Uint8List.fromList(utf8.encode(b.toString())), '$baseName.doc');
    }

    if (fmt == _Fmt.pdf) {
      const pageW = 612.0, pageH = 792.0, marginX = 36.0;
      const topY = 740.0, groupH = 22.0, subH = 20.0, rowH = 22.0;
      final tableW = pageW - marginX * 2;
      final hasFirst = _showFirst;
      final lblW = hasFirst ? (activeCols.isEmpty ? tableW : tableW * 0.44) : 0.0;
      final colW = activeCols.isEmpty ? 0.0 : (tableW - lblW) / activeCols.length;

      final ops = StringBuffer();
      void rect(double x, double y, double w, double h, {List<double>? fill, List<double>? stroke, double lw = 0.7}) {
        if (fill != null) ops.writeln('${fill[0]} ${fill[1]} ${fill[2]} rg $x $y $w $h re f');
        if (stroke != null) ops.writeln('$lw w ${stroke[0]} ${stroke[1]} ${stroke[2]} RG $x $y $w $h re S');
      }
      void textAt(String txt, double x, double y, {bool bold = false, double size = 9, List<double> rgb = const [0.06, 0.06, 0.06], bool rightAlign = false}) {
        final font = bold ? '/F2' : '/F1';
        final estW = txt.length * size * 0.48;
        final tx = rightAlign ? (x - estW - 5) : (x + 5);
        ops.writeln('BT $font $size Tf ${rgb[0]} ${rgb[1]} ${rgb[2]} rg $tx $y Td (${_pdfEsc(txt)}) Tj ET');
      }

      textAt(title, marginX, topY + 18, bold: true, size: 12, rgb: const [0.05, 0.28, 0.63]);

      final hdrY = topY - groupH;
      final subY = hdrY - subH;

      if (hasFirst) {
        rect(marginX, subY, lblW, groupH + subH, fill: const [0.05, 0.28, 0.63], stroke: const [0.56, 0.79, 0.98]);
        textAt('Partisipasi Sekolah', marginX, subY + (groupH + subH) * 0.5 - 3, bold: true, size: 9, rgb: const [1, 1, 1]);
      }
      final curXStart = marginX + lblW;
      if (activeCount > 0) {
        final w = colW * activeCount;
        rect(curXStart, hdrY, w, groupH, fill: const [0.05, 0.28, 0.63], stroke: const [0.56, 0.79, 0.98]);
        textAt(groupTitle, curXStart + w * 0.16, hdrY + 7, bold: true, size: 9, rgb: const [1, 1, 1]);
      }

      var curX = curXStart;
      for (final c in activeCols) {
        const fill = [0.05, 0.28, 0.63];
        rect(curX, subY, colW, subH, fill: fill, stroke: const [0.56, 0.79, 0.98]);
        textAt(c.label, curX + colW * 0.22, subY + 6, bold: true, size: 8.5, rgb: const [1, 1, 1]);
        curX += colW;
      }

      var y = subY - rowH;
      for (var i = 0; i < rows.length; i++) {
        final isTotal = i == rows.length - 1;
        final fill = isTotal ? const [0.73, 0.87, 0.98] : (i.isEven ? const [0.96, 0.98, 1.0] : const [0.89, 0.95, 0.99]);
        var rx = marginX;
        for (var j = 0; j < rows[i].length; j++) {
          final isLbl = hasFirst && j == 0;
          final w = isLbl ? lblW : colW;
          rect(rx, y, w, rowH, fill: fill, stroke: const [0.56, 0.79, 0.98], lw: 0.45);
          textAt(rows[i][j], isLbl ? rx : rx + w, y + 7, bold: isTotal, size: 8.5, rightAlign: !isLbl);
          rx += w;
        }
        y -= rowH;
      }

      rect(marginX, y - 6, tableW, 20, fill: const [0.96, 0.98, 1.0], stroke: const [0.56, 0.79, 0.98], lw: 0.5);
      textAt(foot, marginX, y + 1, size: 8.5);

      final streamStr = ops.toString();
      final pdf = StringBuffer('%PDF-1.4\n');
      final off = <int>[0];
      void obj(int id, String body) {
        off.add(pdf.length);
        pdf.write('$id 0 obj\n$body\nendobj\n');
      }
      obj(1, '<< /Type /Catalog /Pages 2 0 R >>');
      obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
      obj(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $pageW $pageH] /Resources << /Font << /F1 4 0 R /F2 6 0 R >> >> /Contents 5 0 R >>');
      obj(4, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
      obj(5, '<< /Length ${latin1.encode(streamStr).length} >>\nstream\n$streamStr\nendstream');
      obj(6, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');
      final xref = pdf.length;
      pdf.write('xref\n0 ${off.length}\n0000000000 65535 f \n');
      for (var i = 1; i < off.length; i++) {
        pdf.write('${off[i].toString().padLeft(10, '0')} 00000 n \n');
      }
      pdf.write('trailer\n<< /Size ${off.length} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF');
      return _normalizeExportBytes(fmt, Uint8List.fromList(latin1.encode(pdf.toString())), '$baseName.pdf');
    }

    return _normalizeExportBytes(fmt, _xlsxBytes(headers, rows), '$baseName.xlsx');
  }

  Uint8List _normalizeExportBytes(dynamic format, Uint8List bytes, String exportedFileName) {
    final name = exportedFileName.toLowerCase();
    final fmtStr = format.toString().toLowerCase();
    final isWord = name.endsWith('.doc') || name.endsWith('.docx') || fmtStr.contains('word') || fmtStr.contains('doc');
    final isPdf = name.endsWith('.pdf') || fmtStr.contains('pdf');
    if (isWord || isPdf) return bytes;

    final isCsv = name.endsWith('.csv') || fmtStr.contains('csv');
    if (isCsv) {
      final rawText = utf8.decode(bytes, allowMalformed: true);
      final numPattern = RegExp(r'(?<![A-Za-z0-9_])-?\d+(?:\.\d+)?');
      final lines = rawText.split('\n');
      final cleanedLines = lines.map((line) {
        if (line.trim().isEmpty) return line;
        final sep = line.contains(';') && !line.contains(',') ? ';' : ',';
        final cols = line.split(sep);
        for (int i = 1; i < cols.length; i++) {
          cols[i] = cols[i].replaceAllMapped(numPattern, (m) {
            final parsed = double.tryParse(m.group(0)!);
            return parsed == null ? m.group(0)! : parsed.toStringAsFixed(2);
          });
        }
        return cols.join(sep);
      });
      return Uint8List.fromList(utf8.encode(cleanedLines.join('\n')));
    }

    final isXlsx = name.endsWith('.xlsx') || fmtStr.contains('xlsx');
    if (isXlsx) {
      try {
        return _forceTwoDecimalsInXlsx(bytes);
      } catch (_) {
        return bytes;
      }
    }
    return bytes;
  }

  Uint8List _forceTwoDecimalsInXlsx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    final output = Archive();
    final decimalFormatCodeRegex = RegExp(r'0\.0+');
    final numFmtIdAttrRegex = RegExp(r'numFmtId="(0|2|4)"');
    final cellTagRegex = RegExp(r'<c\b([^>]*)>([\s\S]*?)</c>');
    final vTagRegex = RegExp(r'(<v[^>]*>)([^<]+)(</v>)');
    final numberRegex = RegExp(r'^-?\d+(?:\.\d+)?$');
    final firstColRegex = RegExp(r'\br="A\d+"');

    for (final file in archive) {
      if (!file.isFile) {
        output.addFile(file);
        continue;
      }
      final data = file.content as List<int>;
      final path = file.name;

      if (path == 'xl/styles.xml') {
        var xml = utf8.decode(data, allowMalformed: true);
        xml = xml.replaceAllMapped(RegExp(r'formatCode="([^"]*)"'), (m) {
          final cleaned = m.group(1)!.replaceAll(decimalFormatCodeRegex, '0.00');
          return 'formatCode="$cleaned"';
        });
        xml = xml.replaceAllMapped(numFmtIdAttrRegex, (_) => 'numFmtId="2"');
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }

      if (path.startsWith('xl/worksheets/sheet') && path.endsWith('.xml')) {
        var xml = utf8.decode(data, allowMalformed: true);
        xml = xml.replaceAllMapped(cellTagRegex, (match) {
          final attrs = match.group(1)!;
          final inner = match.group(2)!;
          if (firstColRegex.hasMatch(attrs) || attrs.contains('t="s"') || attrs.contains('t="str"') || attrs.contains('t="inlineStr"')) {
            return match.group(0)!;
          }
          final updatedInner = inner.replaceAllMapped(vTagRegex, (vMatch) {
            final raw = vMatch.group(2)!.trim();
            if (!numberRegex.hasMatch(raw)) return vMatch.group(0)!;
            final parsed = double.tryParse(raw);
            if (parsed == null) return vMatch.group(0)!;
            return '${vMatch.group(1)}${parsed.toStringAsFixed(2)}${vMatch.group(3)}';
          });
          return '<c$attrs>$updatedInner</c>';
        });
        final encoded = utf8.encode(xml);
        output.addFile(ArchiveFile(path, encoded.length, encoded));
        continue;
      }
      output.addFile(ArchiveFile(path, data.length, data));
    }
    final zipped = ZipEncoder().encode(output);
    return zipped == null ? bytes : Uint8List.fromList(zipped);
  }

  Uint8List _xlsxBytes(List<String> headers, List<List<String>> rows) {
    String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
    String ref(int i) => String.fromCharCode(65 + (i % 26));
    final sb = StringBuffer('<row r="1">${[for (var c = 0; c < headers.length; c++) '<c r="${ref(c)}1" t="inlineStr"><is><t>${esc(headers[c])}</t></is></c>'].join()}</row>');
    for (var r = 0; r < rows.length; r++) {
      final rn = r + 2;
      sb.write('<row r="$rn">');
      for (var c = 0; c < rows[r].length; c++) {
        final v = rows[r][c], n = double.tryParse(v.replaceAll(',', '.'));
        sb.write(c > 0 && n != null ? '<c r="${ref(c)}$rn" s="1"><v>${n.toStringAsFixed(2)}</v></c>' : '<c r="${ref(c)}$rn" t="inlineStr"><is><t>${esc(v)}</t></is></c>');
      }
      sb.write('</row>');
    }
    final files = <String, String>{
      '[Content_Types].xml': '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>',
      '_rels/.rels': '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
      'xl/workbook.xml': '<?xml version="1.0" encoding="UTF-8"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Parsek" sheetId="1" r:id="rId1"/></sheets></workbook>',
      'xl/_rels/workbook.xml.rels': '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>',
      'xl/styles.xml': '<?xml version="1.0" encoding="UTF-8"?><styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="1"><numFmt numFmtId="164" formatCode="0.00"/></numFmts><fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts><fills count="1"><fill><patternFill patternType="none"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs></styleSheet>',
      'xl/worksheets/sheet1.xml': '<?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>$sb</sheetData></worksheet>',
    };
    final ar = Archive();
    files.forEach((k, v) => ar.addFile(ArchiveFile(k, utf8.encode(v).length, utf8.encode(v))));
    return Uint8List.fromList(ZipEncoder().encode(ar)!);
  }

  Future<void> _saveToInternalStorage(BuildContext context, Uint8List bytes, String fileName) async {
    try {
      Directory? targetDir;
      if (Platform.isAndroid) {
        final status = await Permission.storage.status;
        if (!status.isGranted && !status.isPermanentlyDenied) await Permission.storage.request();
        final downloadDir = Directory('/storage/emulated/0/Download');
        targetDir = await downloadDir.exists() ? downloadDir : await getExternalStorageDirectory();
      } else if (Platform.isIOS) {
        targetDir = await getApplicationDocumentsDirectory();
      } else {
        targetDir = await getDownloadsDirectory();
      }
      if (targetDir == null) throw Exception('Direktori penyimpanan tidak ditemukan.');
      final filePath = '${targetDir.path}/$fileName';
      await File(filePath).writeAsBytes(bytes, flush: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File tersimpan di:\n$filePath'), backgroundColor: _blueP, duration: const Duration(seconds: 4)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan file: $e'), backgroundColor: Colors.red.shade700),
      );
    }
  }

  Future<void> _shareToOtherApps(BuildContext context, Uint8List bytes, String fileName) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(ShareParams(files: [XFile(tempFile.path)], subject: fileName, text: 'Data $fileName'));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan file: $e'), backgroundColor: Colors.red.shade700),
      );
    }
  }

  Future<void> _showExportSheet(BuildContext ctx, Uint8List bytes, String name) => showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (sc) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: Text('Ekspor: $name', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), textAlign: TextAlign.center),
                ),
                const Divider(),
                ListTile(
                  dense: true,
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE3F2FD), child: Icon(Icons.download_rounded, color: _blueP)),
                  title: const Text('Simpan ke Penyimpanan HP', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Simpan langsung ke folder Download'),
                  onTap: () { Navigator.pop(sc); _saveToInternalStorage(ctx, bytes, name); },
                ),
                ListTile(
                  dense: true,
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE3F2FD), child: Icon(Icons.share_rounded, color: _blueP)),
                  title: const Text('Kirim ke Google Drive, Email, dll.', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Bagikan file melalui aplikasi lain'),
                  onTap: () { Navigator.pop(sc); _shareToOtherApps(ctx, bytes, name); },
                ),
              ],
            ),
          ),
        ),
      );

  Future<void> _openColMenu(BuildContext ctx) async {
    final box = _colBtnKey.currentContext?.findRenderObject() as RenderBox?;
    final ov = Overlay.of(ctx).context.findRenderObject() as RenderBox?;
    if (box == null || ov == null) return;
    final pos = box.localToGlobal(Offset.zero, ancestor: ov);
    await showGeneralDialog<void>(
      context: ctx,
      barrierDismissible: true,
      barrierLabel: 'cols',
      barrierColor: Colors.transparent,
      pageBuilder: (dc, _, _) => StatefulBuilder(
        builder: (c, setM) {
          Widget item(String label, bool checked, bool pinned, VoidCallback onChk, VoidCallback? onPin) => InkWell(
                onTap: onChk,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Row(children: [
                    SizedBox(width: 22, height: 22, child: Checkbox(value: checked, activeColor: _blueP, visualDensity: VisualDensity.compact, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, side: const BorderSide(color: _blueP, width: 1.5), onChanged: (_) => onChk())),
                    const SizedBox(width: 12),
                    Expanded(child: Text(label, style: const TextStyle(fontSize: 13.0))),
                    InkWell(onTap: onPin, child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.push_pin, size: 16, color: pinned ? _blueS : Colors.grey.shade400))),
                  ]),
                ),
              );
          return Stack(children: [
            Positioned(
              left: (pos.dx - 180).clamp(12.0, ov.size.width - 252.0),
              top: pos.dy + box.size.height + 4,
              width: 240,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * .65),
                child: Material(
                  color: Colors.white,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(height: 6),
                      item('Partisipasi Sekolah', _showFirst, _pinFirst, () { if (!_showFirst || _visible.isNotEmpty) setState(() => _showFirst = !_showFirst); setM(() {}); }, () { setState(() => _pinFirst = !_pinFirst); setM(() {}); }),
                      for (final col in _Col.values)
                        item(col.label, _visible.contains(col), false, () {
                          setState(() {
                            if (_visible.contains(col)) { if (_visible.length > 1 || _showFirst) _visible.remove(col); } else { _visible.add(col); }
                          });
                          setM(() {});
                        }, null),
                      const Divider(height: 1),
                      ListTile(dense: true, leading: const Icon(Icons.refresh_rounded, size: 18), title: const Text('Reset columns'), onTap: () { setState(() { _showFirst = true; _pinFirst = true; _visible = _Col.values.toSet(); }); Navigator.pop(dc); }),
                    ]),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Future<void> _openExportMenu(BuildContext ctx, List<String> headers, List<List<String>> rows, String yearSuffix) async {
    final box = _expBtnKey.currentContext?.findRenderObject() as RenderBox?;
    final ov = Overlay.of(ctx).context.findRenderObject() as RenderBox?;
    if (box == null || ov == null) return;
    final pos = box.localToGlobal(Offset.zero, ancestor: ov);
    final fmt = await showMenu<_Fmt>(
      context: ctx,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      position: RelativeRect.fromLTRB(pos.dx - 150, pos.dy + box.size.height + 4, ov.size.width - pos.dx - box.size.width, 0),
      items: const [
        PopupMenuItem(value: _Fmt.xlsx, child: ListTile(dense: true, leading: Icon(Icons.grid_on_rounded, color: Color(0xFF2E7D32)), title: Text('Export Excel'))),
        PopupMenuItem(value: _Fmt.csv, child: ListTile(dense: true, leading: Icon(Icons.table_chart_outlined, color: Color(0xFF00796B)), title: Text('Export CSV'))),
        PopupMenuItem(value: _Fmt.doc, child: ListTile(dense: true, leading: Icon(Icons.description_rounded, color: Color(0xFF1565C0)), title: Text('Export Word'))),
        PopupMenuItem(value: _Fmt.pdf, child: ListTile(dense: true, leading: Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD32F2F)), title: Text('Save PDF'))),
      ],
    );
    if (fmt != null && ctx.mounted) {
      await _showExportSheet(
        ctx,
        _exportBytes(fmt, headers, rows, yearSuffix),
        'parsek_$yearSuffix.${fmt.name}',
      );
    }
  }

  Widget _cell(String text, double w, double h, Color bg, {Alignment align = Alignment.centerRight, Color fg = const Color(0xFF111111), bool bold = false, double fs = 12, double bw = .35, Color bc = _border}) =>
      Container(width: w, height: h, alignment: align, padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: bg, border: Border.all(color: bc, width: bw)), child: Text(text, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: fs, color: fg, fontWeight: bold ? FontWeight.bold : FontWeight.normal)));

  double _calcFirstColWidth(double screenWidth, Iterable<String> labels) {
    final baseWidth = (screenWidth * .50).clamp(190.0, 340.0);
    double maxTextWidth = 0;
    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.normal);
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      if (painter.width > maxTextWidth) maxTextWidth = painter.width;
    }
    return (maxTextWidth + 28).clamp(baseWidth, 400.0);
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.sizeOf(context).width;
    const dw = 78.0;
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder(
        future: _future,
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) return const Center(child: CircularProgressIndicator(strokeWidth: 3));
          if (snap.hasError) return const Center(child: Text('Database Error'));
          final rawItems = (snap.data as List?) ?? const [];
          final grouped = _group(rawItems);
          if (grouped.isEmpty) return const Center(child: Text('Data tidak tersedia.'));
          final yearSuffix = _extractYear(rawItems);

          final entries = grouped.entries.toList();
          final jw = _calcFirstColWidth(sw, [...entries.map((e) => e.key), 'Partisipasi Sekolah', 'Total']);
          final totalRow = _calcTotal(grouped);
          final cols = _Col.values.where(_visible.contains).toList();
          final headers = [if (_showFirst) 'Partisipasi Sekolah', ...cols.map((c) => c.label)];
          final exportRows = [
            for (final e in entries)
              [if (_showFirst) e.key, ...cols.map((c) => e.value[c] == null ? '-' : e.value[c]!.toStringAsFixed(2))],
            [if (_showFirst) 'Total', ...cols.map((c) => totalRow[c]!.toStringAsFixed(2))],
          ];

          Widget firstHdr() => _cell('Partisipasi Sekolah', jw, 70, _blueP, align: Alignment.center, fg: Colors.white, bold: true, fs: 12.5, bw: .5, bc: Colors.white24);
          Widget firstBody() => Column(children: [
                for (var i = 0; i < entries.length; i++) _cell(entries[i].key, jw, 44, i.isEven ? _even : _odd, align: Alignment.centerLeft),
                _cell('Total', jw, 44, const Color(0xFFBBDEFB), align: Alignment.centerLeft, bold: true),
              ]);

          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 46,
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                IconButton(key: _colBtnKey, icon: const Icon(Icons.view_column_outlined, color: Color(0xFF424242)), onPressed: () => _openColMenu(ctx)),
                IconButton(key: _expBtnKey, icon: const Icon(Icons.download_rounded, color: Color(0xFF424242)), onPressed: () => _openExportMenu(ctx, headers, exportRows, yearSuffix)),
              ]),
            ),
            // Fixed header row (stays pinned on vertical scroll, synced horizontally)
            Row(children: [
              if (_showFirst && _pinFirst) firstHdr(),
              Expanded(
                child: SingleChildScrollView(
                  controller: _hdrCtrl,
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      if (_showFirst && !_pinFirst) firstHdr(),
                      if (cols.isNotEmpty) _cell('Partisipasi Sekolah', dw * cols.length, 36, _blueP, align: Alignment.center, fg: Colors.white, bold: true, fs: 12.5, bw: .5, bc: Colors.white24),
                    ]),
                    Row(children: [
                      if (_showFirst && !_pinFirst) SizedBox(width: jw, height: 34),
                      for (final c in cols) _cell(c.label, dw, 34, _blueP, align: Alignment.center, fg: Colors.white, bold: true, bw: .5, bc: Colors.white24),
                    ]),
                  ]),
                ),
              ),
            ]),
            // Vertically scrollable body with pinned first column when _showFirst && _pinFirst
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (_showFirst && _pinFirst) firstBody(),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _bodyCtrl,
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: Column(children: [
                          for (var i = 0; i < entries.length; i++)
                            Row(children: [
                              if (!_showFirst) _cell(entries[i].key, jw, 44, i.isEven ? _even : _odd, align: Alignment.centerLeft),
                              for (final c in cols) _cell(entries[i].value[c] == null ? '-' : Format.convertTo(entries[i].value[c]!, 2), dw, 44, i.isEven ? _even : _odd),
                            ]),
                          Row(children: [
                            if (!_showFirst) _cell('Total', jw, 44, const Color(0xFFBBDEFB), align: Alignment.centerLeft, bold: true),
                            for (final c in cols) _cell(Format.convertTo(totalRow[c]!, 2), dw, 44, const Color(0xFFBBDEFB), bold: true),
                          ]),
                        ]),
                      ),
                    ),
                  ]),
                  Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(12, 8, 12, 16), decoration: const BoxDecoration(color: _even, border: Border(top: BorderSide(color: _border))), child: const Text('Sumber Data : Survei Sosial Ekonomi Nasional', style: TextStyle(fontSize: 12))),
                ]),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

extension MyExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}