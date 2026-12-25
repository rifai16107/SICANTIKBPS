// ignore_for_file: camel_case_types, non_constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bps_cilacap/format_angka.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_grafik_apksd_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_grafik_apksma_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_grafik_apksmp_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_grafik_apmsd_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_grafik_apmsma_kabkot.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_kabkot/apm_apk_kabkot/body_grafik_apmsmp_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class RepositoryPendidikanKabkotApmapk {
  final _baseURL = 'https://bps-3301-asap.my.id/api/pendidikankabkot-apmapk';

  Future<List<ModelPendidikanKabkotApmapk>> getData() async {
    final response = await http.get(Uri.parse(_baseURL));

    if (response.statusCode == 200) {
      var cokk = jsonDecode(response.body);
      return (cokk['data'] as List)
          .map(
            (isipendidikan) =>
                ModelPendidikanKabkotApmapk.fromJson(isipendidikan),
          )
          .toList();
    } else {
      throw Exception('Unexpected error occurred!');
    }
  }
}

class ModelPendidikanKabkotApmapk {
  final int id;
  final String wilayah;
  final String apmsd_n5;
  final String apmsmp_n5;
  final String apmsma_n5;
  final String apksd_n5;
  final String apksmp_n5;
  final String apksma_n5;
  final String tahun;

  ModelPendidikanKabkotApmapk({
    required this.id,
    required this.wilayah,
    required this.apmsd_n5,
    required this.apmsmp_n5,
    required this.apmsma_n5,
    required this.apksd_n5,
    required this.apksmp_n5,
    required this.apksma_n5,
    required this.tahun,
  });

  factory ModelPendidikanKabkotApmapk.fromJson(Map<String, dynamic> json) {
    return ModelPendidikanKabkotApmapk(
      id: json['id'],
      wilayah: json['wilayah'],
      apmsd_n5: json['apmsd_n5'],
      apmsmp_n5: json['apmsmp_n5'],
      apmsma_n5: json['apmsma_n5'],
      apksd_n5: json['apksd_n5'],
      apksmp_n5: json['apksmp_n5'],
      apksma_n5: json['apksma_n5'],
      tahun: json['tahun'],
    );
  }
}

class _ColMeta {
  final String id;
  final String label;
  final String subLabel;
  final String group; // 'APM' or 'APK'
  final double width;
  final String Function(ModelPendidikanKabkotApmapk) rawGetter;

  const _ColMeta({
    required this.id,
    required this.label,
    required this.subLabel,
    required this.group,
    required this.width,
    required this.rawGetter,
  });
}

class PendidikanKabkotApmapkE extends StatefulWidget {
  const PendidikanKabkotApmapkE({Key? key}) : super(key: key);

  @override
  State<PendidikanKabkotApmapkE> createState() =>
      _PendidikanKabkotApmapkEState();
}

class _PendidikanKabkotApmapkEState extends State<PendidikanKabkotApmapkE> {
  final RepositoryPendidikanKabkotApmapk _repository =
      RepositoryPendidikanKabkotApmapk();
  late final Future<List<ModelPendidikanKabkotApmapk>> _futureData =
      _repository.getData();

  final ScrollController _headerHScroll = ScrollController();
  final ScrollController _bodyHScroll = ScrollController();
  final ScrollController _bodyVScroll = ScrollController();
  bool _syncingFromHeader = false;
  bool _syncingFromBody = false;

  static const Color _bluePrimary = Color(0xFF0D47A1);
  static const Color _rowLight = Color(0xFFF5FAFF);
  static const Color _rowAlt = Color(0xFFE3F2FD);
  static const Color _gridBorder = Color(0xFFBBDEFB);
  static const Color _headerDivider = Color(0xFF42A5F5);

  static const double _firstColWidth = 140.0;
  static const double _numColWidth = 85.0;
  static const double _headerHeight = 56.0;
  static const double _groupRowHeight = 26.0;
  static const double _rowHeight = 30.0;

  late final List<_ColMeta> _metricCols = [
    _ColMeta(
      id: 'apmsd_n5',
      label: 'APM SD',
      subLabel: 'SD',
      group: 'APM',
      width: _numColWidth,
      rawGetter: (d) => d.apmsd_n5,
    ),
    _ColMeta(
      id: 'apmsmp_n5',
      label: 'APM SMP',
      subLabel: 'SMP',
      group: 'APM',
      width: _numColWidth,
      rawGetter: (d) => d.apmsmp_n5,
    ),
    _ColMeta(
      id: 'apmsma_n5',
      label: 'APM SMA',
      subLabel: 'SMA',
      group: 'APM',
      width: _numColWidth,
      rawGetter: (d) => d.apmsma_n5,
    ),
    _ColMeta(
      id: 'apksd_n5',
      label: 'APK SD',
      subLabel: 'SD',
      group: 'APK',
      width: _numColWidth,
      rawGetter: (d) => d.apksd_n5,
    ),
    _ColMeta(
      id: 'apksmp_n5',
      label: 'APK SMP',
      subLabel: 'SMP',
      group: 'APK',
      width: _numColWidth,
      rawGetter: (d) => d.apksmp_n5,
    ),
    _ColMeta(
      id: 'apksma_n5',
      label: 'APK SMA',
      subLabel: 'SMA',
      group: 'APK',
      width: _numColWidth,
      rawGetter: (d) => d.apksma_n5,
    ),
  ];

  final Map<String, bool> _visibleCols = {
    'wilayah': true,
    'apmsd_n5': true,
    'apmsmp_n5': true,
    'apmsma_n5': true,
    'apksd_n5': true,
    'apksmp_n5': true,
    'apksma_n5': true,
  };

  final Set<String> _pinnedCols = {'wilayah'};

  @override
  void initState() {
    super.initState();
    _headerHScroll.addListener(() {
      if (_syncingFromBody) return;
      _syncingFromHeader = true;
      if (_bodyHScroll.hasClients) {
        _bodyHScroll.jumpTo(_headerHScroll.offset);
      }
      _syncingFromHeader = false;
    });

    _bodyHScroll.addListener(() {
      if (_syncingFromHeader) return;
      _syncingFromBody = true;
      if (_headerHScroll.hasClients) {
        _headerHScroll.jumpTo(_bodyHScroll.offset);
      }
      _syncingFromBody = false;
    });
  }

  @override
  void dispose() {
    _headerHScroll.dispose();
    _bodyHScroll.dispose();
    _bodyVScroll.dispose();
    super.dispose();
  }

  double _num(String? v) {
    if (v == null) return 0.0;
    return double.tryParse(v.replaceAll(',', '').trim()) ?? 0.0;
  }

  String _fmt(double? v) => Format.convertTo(v ?? 0.0, 2);

  String _substr(String value, int start, int end) {
    if (value.isEmpty) return '';
    final safeStart = start.clamp(0, value.length);
    final safeEnd = end.clamp(safeStart, value.length);
    return value.substring(safeStart, safeEnd);
  }

  String _extractYear(List<ModelPendidikanKabkotApmapk> items) {
    if (items.isEmpty) return '';
    final raw = items.first.tahun.trim();
    if (raw.isEmpty) return '';
    return _substr(raw, 20, 24);
  }

  List<_ColMeta> _activeVisibleMetricCols() {
    return _metricCols.where((c) => _visibleCols[c.id] ?? true).toList();
  }

  String _escapeXml(String s) {
    return s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  Uint8List _buildCsvBytes(
    List<ModelPendidikanKabkotApmapk> items,
    List<_ColMeta> cols,
  ) {
    final buffer = StringBuffer();
    final headers = <String>[
      if (_visibleCols['wilayah'] ?? true) 'Kabupaten/Kota',
      ...cols.map((c) => c.label),
    ];
    buffer.writeln(headers.join(','));

    for (final row in items) {
      final cells = <String>[
        if (_visibleCols['wilayah'] ?? true)
          '"${row.wilayah.replaceAll('"', '""')}"',
        ...cols.map((c) => _num(c.rawGetter(row)).toStringAsFixed(2)),
      ];
      buffer.writeln(cells.join(','));
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  /// Builds a styled landscape Word (.docx) table matching the on-screen
  /// grouped APM/APK header, cell borders, alternating fills, and alignment.
  Uint8List _buildDocxBytes(
    List<ModelPendidikanKabkotApmapk> items,
    List<_ColMeta> cols,
    String title,
  ) {
    final showWilayah = _visibleCols['wilayah'] ?? true;
    final apmCols = cols.where((c) => c.group == 'APM').toList();
    final apkCols = cols.where((c) => c.group == 'APK').toList();
    final orderedCols = <_ColMeta>[...apmCols, ...apkCols];

    const totalTwips = 15120;
    final firstTwips = showWilayah ? 3360 : 0;
    final metricCount = orderedCols.isEmpty ? 1 : orderedCols.length;
    final metricTwips = orderedCols.isEmpty
        ? 0
        : ((totalTwips - firstTwips) / metricCount).floor();
    final colWidthsTwips = <int>[
      if (showWilayah) firstTwips,
      ...orderedCols.map((_) => metricTwips),
    ];

    final gridXml = StringBuffer();
    for (final w in colWidthsTwips) {
      gridXml.write('<w:gridCol w:w="$w"/>');
    }

    String groupHeaderXml(String groupTitle, List<_ColMeta> groupCols) {
      if (groupCols.isEmpty) return '';
      final span = groupCols.length;
      final width = metricTwips * span;
      final mergeTag = span > 1 ? '<w:gridSpan w:val="$span"/>' : '';
      return '<w:tc>'
          '<w:tcPr>'
          '<w:tcW w:w="$width" w:type="dxa"/>'
          '$mergeTag'
          '<w:shd w:val="clear" w:color="auto" w:fill="0D47A1"/>'
          '<w:vAlign w:val="center"/>'
          '</w:tcPr>'
          '<w:p>'
          '<w:pPr><w:jc w:val="center"/><w:spacing w:before="35" w:after="35"/></w:pPr>'
          '<w:r><w:rPr><w:b/><w:color w:val="FFFFFF"/><w:sz w:val="17"/><w:szCs w:val="17"/></w:rPr>'
          '<w:t>${_escapeXml(groupTitle)}</w:t></w:r>'
          '</w:p>'
          '</w:tc>';
    }

    final headerRow1 = StringBuffer()
      ..write('<w:tr><w:tblHeader/><w:cantSplit/>');
    if (showWilayah) {
      headerRow1.write(
        '<w:tc>'
        '<w:tcPr>'
        '<w:tcW w:w="$firstTwips" w:type="dxa"/>'
        '<w:vMerge w:val="restart"/>'
        '<w:shd w:val="clear" w:color="auto" w:fill="0D47A1"/>'
        '<w:vAlign w:val="center"/>'
        '</w:tcPr>'
        '<w:p>'
        '<w:pPr><w:jc w:val="center"/><w:spacing w:before="40" w:after="40"/></w:pPr>'
        '<w:r><w:rPr><w:b/><w:color w:val="FFFFFF"/><w:sz w:val="17"/><w:szCs w:val="17"/></w:rPr>'
        '<w:t>Kabupaten/Kota</w:t></w:r>'
        '</w:p>'
        '</w:tc>',
      );
    }
    headerRow1.write(groupHeaderXml('APM', apmCols));
    headerRow1.write(groupHeaderXml('APK', apkCols));
    headerRow1.write('</w:tr>');

    final headerRow2 = StringBuffer()
      ..write('<w:tr><w:tblHeader/><w:cantSplit/>');
    if (showWilayah) {
      headerRow2.write(
        '<w:tc>'
        '<w:tcPr>'
        '<w:tcW w:w="$firstTwips" w:type="dxa"/>'
        '<w:vMerge/>'
        '<w:shd w:val="clear" w:color="auto" w:fill="0D47A1"/>'
        '<w:vAlign w:val="center"/>'
        '</w:tcPr>'
        '<w:p/>'
        '</w:tc>',
      );
    }
    for (final c in orderedCols) {
      headerRow2.write(
        '<w:tc>'
        '<w:tcPr>'
        '<w:tcW w:w="$metricTwips" w:type="dxa"/>'
        '<w:shd w:val="clear" w:color="auto" w:fill="0D47A1"/>'
        '<w:vAlign w:val="center"/>'
        '</w:tcPr>'
        '<w:p>'
        '<w:pPr><w:jc w:val="center"/><w:spacing w:before="35" w:after="35"/></w:pPr>'
        '<w:r><w:rPr><w:b/><w:color w:val="FFFFFF"/><w:sz w:val="17"/><w:szCs w:val="17"/></w:rPr>'
        '<w:t>${_escapeXml(c.subLabel)}</w:t></w:r>'
        '</w:p>'
        '</w:tc>',
      );
    }
    headerRow2.write('</w:tr>');

    final rowsXml = StringBuffer()
      ..write(headerRow1.toString())
      ..write(headerRow2.toString());

    for (var r = 0; r < items.length; r++) {
      final row = items[r];
      final isProv = row.wilayah.toLowerCase().contains('jawa tengah');
      final fillHex = r.isEven ? 'F5FAFF' : 'E3F2FD';
      final boldTag = isProv ? '<w:b/>' : '';

      final vals = <String>[
        if (showWilayah) row.wilayah,
        ...orderedCols.map((c) => _fmt(_num(c.rawGetter(row)))),
      ];

      rowsXml.write('<w:tr><w:cantSplit/>');
      for (var i = 0; i < vals.length; i++) {
        final w = colWidthsTwips[i];
        final isNumericCol = !showWilayah || i > 0;
        final align = isNumericCol ? 'right' : 'left';
        rowsXml.write(
          '<w:tc>'
          '<w:tcPr>'
          '<w:tcW w:w="$w" w:type="dxa"/>'
          '<w:shd w:val="clear" w:color="auto" w:fill="$fillHex"/>'
          '<w:vAlign w:val="center"/>'
          '</w:tcPr>'
          '<w:p>'
          '<w:pPr><w:jc w:val="$align"/><w:spacing w:before="30" w:after="30"/></w:pPr>'
          '<w:r><w:rPr>$boldTag<w:color w:val="111111"/><w:sz w:val="16"/><w:szCs w:val="16"/></w:rPr>'
          '<w:t>${_escapeXml(vals[i])}</w:t></w:r>'
          '</w:p>'
          '</w:tc>',
        );
      }
      rowsXml.write('</w:tr>');
    }

    final documentXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p>
      <w:pPr><w:spacing w:before="0" w:after="120"/></w:pPr>
      <w:r><w:rPr><w:b/><w:color w:val="0D47A1"/><w:sz w:val="26"/><w:szCs w:val="26"/></w:rPr>
      <w:t>${_escapeXml(title.replaceAll('_', ' ').toUpperCase())}</w:t></w:r>
    </w:p>
    <w:tbl>
      <w:tblPr>
        <w:tblW w:w="$totalTwips" w:type="dxa"/>
        <w:tblLayout w:type="fixed"/>
        <w:tblBorders>
          <w:top w:val="single" w:sz="6" w:space="0" w:color="42A5F5"/>
          <w:bottom w:val="single" w:sz="6" w:space="0" w:color="42A5F5"/>
          <w:left w:val="single" w:sz="6" w:space="0" w:color="42A5F5"/>
          <w:right w:val="single" w:sz="6" w:space="0" w:color="42A5F5"/>
          <w:insideH w:val="single" w:sz="4" w:space="0" w:color="BBDEFB"/>
          <w:insideV w:val="single" w:sz="4" w:space="0" w:color="BBDEFB"/>
        </w:tblBorders>
        <w:tblCellMar>
          <w:top w:w="50" w:type="dxa"/>
          <w:bottom w:w="50" w:type="dxa"/>
          <w:left w:w="90" w:type="dxa"/>
          <w:right w:w="90" w:type="dxa"/>
        </w:tblCellMar>
      </w:tblPr>
      <w:tblGrid>$gridXml</w:tblGrid>
      $rowsXml
    </w:tbl>
    <w:p>
      <w:pPr><w:spacing w:before="120" w:after="0"/></w:pPr>
      <w:r><w:rPr><w:b/><w:sz w:val="17"/><w:szCs w:val="17"/></w:rPr>
      <w:t>Sumber: Survei Sosial Ekonomi Nasional (Susenas)</w:t></w:r>
    </w:p>
    <w:sectPr>
      <w:pgSz w:w="16838" w:h="11906" w:orient="landscape"/>
      <w:pgMar w:top="540" w:right="540" w:bottom="540" w:left="540"/>
    </w:sectPr>
  </w:body>
</w:document>''';

    const contentTypesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>''';

    const relsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';

    final archive = Archive();
    void addFile(String name, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }

    addFile('[Content_Types].xml', contentTypesXml);
    addFile('_rels/.rels', relsXml);
    addFile('word/document.xml', documentXml);

    final zipped = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipped ?? const []);
  }

  String _colLetter(int index) {
    var i = index;
    final sb = StringBuffer();
    while (i >= 0) {
      sb.writeCharCode(65 + (i % 26));
      i = (i ~/ 26) - 1;
    }
    return sb.toString().split('').reversed.join();
  }

  Uint8List _buildXlsxBytes(
    List<ModelPendidikanKabkotApmapk> items,
    List<_ColMeta> cols,
  ) {
    final headers = <String>[
      if (_visibleCols['wilayah'] ?? true) 'Kabupaten/Kota',
      ...cols.map((c) => c.label),
    ];

    final sheetRows = StringBuffer();
    sheetRows.write('<row r="1">');
    for (var c = 0; c < headers.length; c++) {
      final ref = '${_colLetter(c)}1';
      sheetRows.write(
        '<c r="$ref" t="inlineStr"><is><t>${_escapeXml(headers[c])}</t></is></c>',
      );
    }
    sheetRows.write('</row>');

    for (var r = 0; r < items.length; r++) {
      final rowNum = r + 2;
      final row = items[r];
      sheetRows.write('<row r="$rowNum">');
      var colIdx = 0;
      if (_visibleCols['wilayah'] ?? true) {
        final ref = '${_colLetter(colIdx)}$rowNum';
        sheetRows.write(
          '<c r="$ref" t="inlineStr"><is><t>${_escapeXml(row.wilayah)}</t></is></c>',
        );
        colIdx++;
      }
      for (final meta in cols) {
        final ref = '${_colLetter(colIdx)}$rowNum';
        final val = _num(meta.rawGetter(row)).toStringAsFixed(2);
        sheetRows.write('<c r="$ref" s="1"><v>$val</v></c>');
        colIdx++;
      }
      sheetRows.write('</row>');
    }

    final sheetXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>$sheetRows</sheetData>
</worksheet>''';

    const stylesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <numFmts count="1">
    <numFmt numFmtId="164" formatCode="0.00"/>
  </numFmts>
  <fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>
  <fills count="1"><fill><patternFill patternType="none"/></fill></fills>
  <borders count="1"><border/></borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="2">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
  </cellXfs>
</styleSheet>''';

    const workbookXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Data" sheetId="1" r:id="rId1"/>
  </sheets>
</workbook>''';

    const workbookRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';

    const contentTypesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>''';

    const relsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';

    final archive = Archive();
    void addFile(String name, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }

    addFile('[Content_Types].xml', contentTypesXml);
    addFile('_rels/.rels', relsXml);
    addFile('xl/workbook.xml', workbookXml);
    addFile('xl/_rels/workbook.xml.rels', workbookRelsXml);
    addFile('xl/styles.xml', stylesXml);
    addFile('xl/worksheets/sheet1.xml', sheetXml);

    final zipped = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipped ?? const []);
  }

  String _pdfEscape(String s) {
    return s
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }

  String _pdfRgb(Color c) {
    final argb = c.toARGB32();
    final r = ((argb >> 16) & 0xFF) / 255.0;
    final g = ((argb >> 8) & 0xFF) / 255.0;
    final b = (argb & 0xFF) / 255.0;
    return '${r.toStringAsFixed(3)} ${g.toStringAsFixed(3)} ${b.toStringAsFixed(3)}';
  }

  /// Builds a landscape vector-grid PDF matching the on-screen APM/APK
  /// two-tier header, borders, alternating rows, and pagination.
  Uint8List _buildPdfBytes(
    List<ModelPendidikanKabkotApmapk> items,
    List<_ColMeta> cols,
    String title,
  ) {
    const pageW = 842.0;
    const pageH = 595.0;
    const marginX = 24.0;
    const topY = pageH - 28.0;
    const bottomY = 34.0;
    const groupH = 18.0;
    const subH = 18.0;
    const rowH = 14.5;

    final showWilayah = _visibleCols['wilayah'] ?? true;
    final apmCols = cols.where((c) => c.group == 'APM').toList();
    final apkCols = cols.where((c) => c.group == 'APK').toList();
    final orderedCols = <_ColMeta>[...apmCols, ...apkCols];

    final usableW = pageW - marginX * 2;
    final firstW = showWilayah ? 175.0 : 0.0;
    final numCount = orderedCols.isEmpty ? 1 : orderedCols.length;
    final colW = orderedCols.isEmpty ? 0.0 : (usableW - firstW) / numCount;

    final colWidths = <double>[
      if (showWilayah) firstW,
      ...orderedCols.map((_) => colW),
    ];

    void drawCellBox(
      StringBuffer buf,
      double x,
      double yTop,
      double w,
      double h,
      String text, {
      required Color fill,
      required Color fg,
      required Color border,
      required String font,
      required double fontSize,
      required bool alignRight,
      required bool center,
    }) {
      final yBottom = yTop - h;
      buf.writeln('${_pdfRgb(fill)} rg');
      buf.writeln('$x $yBottom $w $h re f');
      buf.writeln('${_pdfRgb(border)} RG');
      buf.writeln('0.6 w');
      buf.writeln('$x $yBottom $w $h re S');

      final maxChars = ((w - 8) / (fontSize * 0.48)).floor().clamp(3, 40);
      final display = text.length > maxChars
          ? '${text.substring(0, maxChars - 1)}~'
          : text;
      final estW = display.length * fontSize * 0.45;
      double tx;
      if (center) {
        tx = x + ((w - estW) / 2).clamp(3.0, w - 3.0);
      } else if (alignRight) {
        tx = (x + w - 5 - estW).clamp(x + 3.0, x + w - 3.0);
      } else {
        tx = x + 5;
      }
      final ty = yBottom + (h - fontSize) * 0.5 + 1.0;

      buf.writeln('BT');
      buf.writeln('/$font $fontSize Tf');
      buf.writeln('${_pdfRgb(fg)} rg');
      buf.writeln('1 0 0 1 ${tx.toStringAsFixed(2)} ${ty.toStringAsFixed(2)} Tm');
      buf.writeln('(${_pdfEscape(display)}) Tj');
      buf.writeln('ET');
    }

    final pages = <String>[];
    var rowIdx = 0;

    while (rowIdx < items.length || pages.isEmpty) {
      final buf = StringBuffer();
      var y = topY;

      buf.writeln('BT');
      buf.writeln('/F2 12 Tf');
      buf.writeln('${_pdfRgb(_bluePrimary)} rg');
      buf.writeln('1 0 0 1 $marginX $y Tm');
      buf.writeln(
        '(${_pdfEscape(title.replaceAll('_', ' ').toUpperCase())}) Tj',
      );
      buf.writeln('ET');
      y -= 18;

      var cx = marginX;
      if (showWilayah) {
        drawCellBox(
          buf,
          cx,
          y,
          firstW,
          groupH + subH,
          'Kabupaten/Kota',
          fill: _bluePrimary,
          fg: Colors.white,
          border: _headerDivider,
          font: 'F2',
          fontSize: 8.5,
          alignRight: false,
          center: true,
        );
        cx += firstW;
      }

      void drawGroupHeader(String label, List<_ColMeta> groupCols) {
        if (groupCols.isEmpty) return;
        final gw = colW * groupCols.length;
        drawCellBox(
          buf,
          cx,
          y,
          gw,
          groupH,
          label,
          fill: _bluePrimary,
          fg: Colors.white,
          border: _headerDivider,
          font: 'F2',
          fontSize: 8.5,
          alignRight: false,
          center: true,
        );
        var sx = cx;
        for (final c in groupCols) {
          drawCellBox(
            buf,
            sx,
            y - groupH,
            colW,
            subH,
            c.subLabel,
            fill: _bluePrimary,
            fg: Colors.white,
            border: _headerDivider,
            font: 'F2',
            fontSize: 8.0,
            alignRight: false,
            center: true,
          );
          sx += colW;
        }
        cx += gw;
      }

      drawGroupHeader('APM', apmCols);
      drawGroupHeader('APK', apkCols);
      y -= (groupH + subH);

      while (rowIdx < items.length && (y - rowH) >= bottomY) {
        final item = items[rowIdx];
        final isProv = item.wilayah.toLowerCase().contains('jawa tengah');
        final fill = rowIdx.isEven ? _rowLight : _rowAlt;
        final vals = <String>[
          if (showWilayah) item.wilayah,
          ...orderedCols.map((c) => _fmt(_num(c.rawGetter(item)))),
        ];

        cx = marginX;
        for (var i = 0; i < colWidths.length; i++) {
          final isNumeric = !showWilayah || i > 0;
          drawCellBox(
            buf,
            cx,
            y,
            colWidths[i],
            rowH,
            vals[i],
            fill: fill,
            fg: const Color(0xFF111111),
            border: _gridBorder,
            font: isProv ? 'F2' : 'F1',
            fontSize: 8.0,
            alignRight: isNumeric,
            center: false,
          );
          cx += colWidths[i];
        }
        y -= rowH;
        rowIdx++;
      }

      buf.writeln('BT');
      buf.writeln('/F1 8 Tf');
      buf.writeln('0.25 0.25 0.25 rg');
      buf.writeln('1 0 0 1 $marginX 16 Tm');
      buf.writeln('(Sumber: Survei Sosial Ekonomi Nasional (Susenas)) Tj');
      buf.writeln('ET');

      pages.add(buf.toString());
      if (items.isEmpty) break;
    }

    final objects = <String>[];
    final pageObjIds = <int>[];
    var nextId = 3;

    final pageSpecs = <({int pageId, int contentId, List<int> bytes})>[];
    for (final p in pages) {
      final contentBytes = latin1.encode(p);
      pageSpecs.add((
        pageId: nextId,
        contentId: nextId + 1,
        bytes: contentBytes,
      ));
      pageObjIds.add(nextId);
      nextId += 2;
    }
    final fontRegularId = nextId++;
    final fontBoldId = nextId++;

    objects.add('1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n');
    objects.add(
      '2 0 obj << /Type /Pages /Kids [${pageObjIds.map((id) => '$id 0 R').join(' ')}] /Count ${pageObjIds.length} >> endobj\n',
    );

    for (final spec in pageSpecs) {
      objects.add(
        '${spec.pageId} 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 $pageW $pageH] /Contents ${spec.contentId} 0 R /Resources << /Font << /F1 $fontRegularId 0 R /F2 $fontBoldId 0 R >> >> >> endobj\n',
      );
      objects.add(
        '${spec.contentId} 0 obj << /Length ${spec.bytes.length} >> stream\n${latin1.decode(spec.bytes)}endstream endobj\n',
      );
    }

    objects.add(
      '$fontRegularId 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n',
    );
    objects.add(
      '$fontBoldId 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >> endobj\n',
    );

    final pdf = StringBuffer()..write('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(pdf.length);
      pdf.write(obj);
    }
    final xrefStart = pdf.length;
    pdf.write('xref\n0 ${objects.length + 1}\n');
    pdf.write('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      pdf.write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf.write(
      'trailer << /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefStart\n%%EOF',
    );
    return Uint8List.fromList(latin1.encode(pdf.toString()));
  }

  Future<void> _showColumnChooserMenu(
    BuildContext context,
    GlobalKey anchorKey,
  ) async {
    final renderBox =
        anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (renderBox == null || overlay == null) return;

    final offset = renderBox.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = RelativeRect.fromLTRB(
      offset.dx,
      offset.dy + renderBox.size.height,
      overlay.size.width - (offset.dx + renderBox.size.width),
      0,
    );

    final entries = <({String id, String label})>[
      (id: 'wilayah', label: 'Kabupaten/Kota'),
      ..._metricCols.map((c) => (id: c.id, label: c.label)),
    ];

    await showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(dialogContext),
                  ),
                ),
                Positioned(
                  left: (rect.left - 190).clamp(8.0, overlay.size.width - 250),
                  top: offset.dy + renderBox.size.height + 4,
                  child: Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 230,
                        maxWidth: 270,
                        maxHeight: 320,
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        children: entries.map((item) {
                          final checked = _visibleCols[item.id] ?? true;
                          final pinned = _pinnedCols.contains(item.id);
                          return InkWell(
                            onTap: () {
                              setState(() {
                                _visibleCols[item.id] = !checked;
                              });
                              setDialogState(() {});
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 2,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    checked
                                        ? Icons.check_box
                                        : Icons.check_box_outline_blank,
                                    color: checked
                                        ? _bluePrimary
                                        : Colors.grey.shade600,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        height: 1.1,
                                        color: Color(0xFF222222),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () {
                                      setState(() {
                                        if (pinned) {
                                          _pinnedCols.remove(item.id);
                                        } else {
                                          _pinnedCols.add(item.id);
                                        }
                                      });
                                      setDialogState(() {});
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.push_pin,
                                        size: 18,
                                        color: pinned
                                            ? _bluePrimary
                                            : Colors.grey.shade400,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showExportMenu(
    BuildContext context,
    GlobalKey anchorKey,
    List<ModelPendidikanKabkotApmapk> items,
    String baseFileName,
  ) async {
    final renderBox =
        anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (renderBox == null || overlay == null) return;

    final offset = renderBox.localToGlobal(Offset.zero, ancestor: overlay);
    final position = RelativeRect.fromLTRB(
      offset.dx,
      offset.dy + renderBox.size.height + 4,
      overlay.size.width - (offset.dx + renderBox.size.width),
      0,
    );

    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      items: const [
        PopupMenuItem(
          value: 'xlsx',
          child: Row(
            children: [
              Icon(Icons.grid_on, color: Color(0xFF2E7D32), size: 20),
              SizedBox(width: 10),
              Text('Export Excel'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'csv',
          child: Row(
            children: [
              Icon(Icons.table_chart, color: Color(0xFF00796B), size: 20),
              SizedBox(width: 10),
              Text('Export CSV'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'docx',
          child: Row(
            children: [
              Icon(Icons.description, color: Color(0xFF1565C0), size: 20),
              SizedBox(width: 10),
              Text('Export Word'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'pdf',
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf, color: Color(0xFFD32F2F), size: 20),
              SizedBox(width: 10),
              Text('Save PDF'),
            ],
          ),
        ),
      ],
    );

    if (selected == null || !context.mounted) return;

    final cols = _activeVisibleMetricCols();
    late final Uint8List bytes;
    late final String fileName;

    switch (selected) {
      case 'xlsx':
        fileName = '$baseFileName.xlsx';
        bytes = _buildXlsxBytes(items, cols);
        break;
      case 'csv':
        fileName = '$baseFileName.csv';
        bytes = _buildCsvBytes(items, cols);
        break;
      case 'docx':
        fileName = '$baseFileName.docx';
        bytes = _buildDocxBytes(items, cols, baseFileName);
        break;
      case 'pdf':
      default:
        fileName = '$baseFileName.pdf';
        bytes = _buildPdfBytes(items, cols, baseFileName);
        break;
    }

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

  Widget _buildGroupHeaderBlock({
    required String groupTitle,
    required List<_ColMeta> cols,
  }) {
    if (cols.isEmpty) return const SizedBox.shrink();
    final groupWidth = cols.fold<double>(0, (sum, c) => sum + c.width);

    return SizedBox(
      width: groupWidth,
      height: _headerHeight,
      child: Column(
        children: [
          Container(
            width: groupWidth,
            height: _groupRowHeight,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: _bluePrimary,
              border: Border(
                left: BorderSide(color: _headerDivider, width: 1.0),
                bottom: BorderSide(color: _headerDivider, width: 1.0),
              ),
            ),
            child: Text(
              groupTitle,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: List.generate(cols.length, (i) {
                return Container(
                  width: cols[i].width,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _bluePrimary,
                    border: Border(
                      left: BorderSide(
                        color: i == 0 ? _headerDivider : Colors.white30,
                        width: i == 0 ? 1.0 : 0.8,
                      ),
                    ),
                  ),
                  child: Text(
                    cols[i].subLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValueCell(String text, {bool isBold = false}) {
    return Container(
      width: _numColWidth,
      height: _rowHeight,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(color: _gridBorder, width: 0.7),
          bottom: BorderSide(color: _gridBorder, width: 0.7),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: const Color(0xFF111111),
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final colChooserKey = GlobalKey();
    final exportKey = GlobalKey();

    return Scaffold(
      body: FutureBuilder<List<ModelPendidikanKabkotApmapk>>(
        future: _futureData,
        builder: (scaffoldContext, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Database Error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(child: Text('Data tidak tersedia.'));
          }

          final year = _extractYear(items);
          final baseFileName = year.isNotEmpty
              ? 'pendidikan_kabkot_apmapk_$year'
              : 'pendidikan_kabkot_apmapk';

          final showWilayah = _visibleCols['wilayah'] ?? true;
          final visibleMetrics = _activeVisibleMetricCols();
          final apmCols = visibleMetrics.where((c) => c.group == 'APM').toList();
          final apkCols = visibleMetrics.where((c) => c.group == 'APK').toList();

          // Reduced height so the last row can be scrolled into view cleanly.
          final double tableHeight = (screenHeight * 0.56).clamp(300.0, 440.0);

          return SafeArea(
            top: false,
            child: ListView(
              padding: EdgeInsets.only(bottom: 48 + bottomInset),
              children: [
                // Toolbar: Column Chooser + Export menu
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        key: colChooserKey,
                        tooltip: 'Pilih Kolom',
                        icon: const Icon(
                          Icons.view_column_outlined,
                          color: Color(0xFF333333),
                        ),
                        onPressed: () => _showColumnChooserMenu(
                          scaffoldContext,
                          colChooserKey,
                        ),
                      ),
                      IconButton(
                        key: exportKey,
                        tooltip: 'Ekspor Data',
                        icon: const Icon(
                          Icons.download_outlined,
                          color: Color(0xFF333333),
                        ),
                        onPressed: () => _showExportMenu(
                          scaffoldContext,
                          exportKey,
                          items,
                          baseFileName,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Table with Pinned First Column + Merged Group Headers
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    height: tableHeight,
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      border: Border.all(color: _headerDivider, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        // HEADER ROW
                        Row(
                          children: [
                            if (showWilayah)
                              Container(
                                width: _firstColWidth,
                                height: _headerHeight,
                                color: _bluePrimary,
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: const Text(
                                  'Kabupaten/\nKota',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _headerHScroll,
                                scrollDirection: Axis.horizontal,
                                physics: const ClampingScrollPhysics(),
                                child: Row(
                                  children: [
                                    _buildGroupHeaderBlock(
                                      groupTitle: 'APM',
                                      cols: apmCols,
                                    ),
                                    _buildGroupHeaderBlock(
                                      groupTitle: 'APK',
                                      cols: apkCols,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // BODY ROWS
                        Expanded(
                          child: ClipRect(
                            child: SingleChildScrollView(
                              controller: _bodyVScroll,
                              scrollDirection: Axis.vertical,
                              physics: const ClampingScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (showWilayah)
                                    SizedBox(
                                      width: _firstColWidth,
                                      child: Column(
                                        children: List.generate(items.length, (i) {
                                          final row = items[i];
                                          final isProv = row.wilayah
                                              .toLowerCase()
                                              .contains('jawa tengah');
                                          return Container(
                                            width: _firstColWidth,
                                            height: _rowHeight,
                                            alignment: Alignment.centerLeft,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: i.isEven
                                                  ? _rowLight
                                                  : _rowAlt,
                                              border: const Border(
                                                bottom: BorderSide(
                                                  color: _gridBorder,
                                                  width: 0.7,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              row.wilayah,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: const Color(0xFF111111),
                                                fontWeight: isProv
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                    ),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      controller: _bodyHScroll,
                                      scrollDirection: Axis.horizontal,
                                      physics: const ClampingScrollPhysics(),
                                      child: Column(
                                        children: List.generate(items.length, (i) {
                                          final row = items[i];
                                          final isProv = row.wilayah
                                              .toLowerCase()
                                              .contains('jawa tengah');
                                          return Container(
                                            color: i.isEven
                                                ? _rowLight
                                                : _rowAlt,
                                            child: Row(
                                              children: visibleMetrics
                                                  .map(
                                                    (c) => _buildValueCell(
                                                      _fmt(
                                                        _num(c.rawGetter(row)),
                                                      ),
                                                      isBold: isProv,
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          );
                                        }),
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
                ),

                const CatatanPendidikanWidget(),
              ],
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
      floatingActionButton: SpeedDial(
        icon: Icons.bar_chart_sharp,
        visible: true,
        foregroundColor: Colors.blue,
        //mini:true,
        //animatedIcon:AnimatedIcons.menu_close,
        activeIcon: Icons.close,
        buttonSize: const Size(45, 45),
        curve: Curves.elasticInOut,
        direction: SpeedDialDirection.up,

        //animatedIconTheme: const IconThemeData(size: 25),
        //animatedIcon: AnimatedIcons.list_view,
        closeManually: false,
        children: [
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikPendidikanKabkotApmsd(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'APM SD',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikPendidikanKabkotApmsmp(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'APM SMP',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikPendidikanKabkotApmsma(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'APM SMA',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikPendidikanKabkotApksd(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'APK SD',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikPendidikanKabkotApksmp(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'APK SMP',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikPendidikanKabkotApksma(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'APK SMA',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
        ],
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

class CatatanPendidikanWidget extends StatelessWidget {
  const CatatanPendidikanWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      alignment: Alignment.centerLeft,
      child: RichText(
        textAlign: TextAlign.left,
        text: const TextSpan(
          text: 'Sumber:',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          children: <TextSpan>[
            TextSpan(
              text: ' Survei Sosial Ekonomi Nasional (Susenas)',
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'Roboto',
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}