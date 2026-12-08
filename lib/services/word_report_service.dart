import 'dart:convert';
import 'dart:ui';
import 'package:archive/archive.dart';
import '../models/project_models.dart';
import 'file_saver.dart';

class WordReportService {
  static Future<String> generateAndShareWordReport({
    required ProjectModel project,
    String? customFileName,
    Rect? sharePositionOrigin,
  }) async {
    final now = DateTime.now();
    final dateStr = '${now.day}/${now.month}/${now.year}';

    final documentXml = _buildDocumentXml(project, dateStr);

    const contentTypesXml =
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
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
    void addXml(String path, String xml) {
      final bytes = utf8.encode(xml);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    addXml('[Content_Types].xml', contentTypesXml);
    addXml('_rels/.rels', relsXml);
    addXml('word/document.xml', documentXml);

    final encodedZip = ZipEncoder().encode(archive);
    if (encodedZip == null) {
      throw Exception('Gagal mengompresi dokumen Word (.docx).');
    }

    final defaultBase =
        'Laporan_${project.contractorName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}';
    final baseName =
        (customFileName != null && customFileName.trim().isNotEmpty)
        ? customFileName.trim()
        : defaultBase;
    final fileName = baseName.toLowerCase().endsWith('.docx')
        ? baseName
        : '$baseName.docx';

    return await saveAndOpenBytesFile(
      bytes: encodedZip,
      fileName: fileName,
      mimeType:
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      subject: 'Dokumen Word - ${project.projectName}',
      text:
          'File Word (.docx) proyek ${project.projectName} (${project.contractorName}) — siap diedit di Word / Google Docs.',
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  static String _esc(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String _p(
    String text, {
    bool bold = false,
    int fontSizeHalfPt = 22,
    String color = '111827',
    String align = 'left',
    bool bottomBorder = false,
    int spaceAfter = 80,
  }) {
    final borderXml = bottomBorder
        ? '<w:pBdr><w:bottom w:val="single" w:sz="16" w:space="4" w:color="1E3A8A"/></w:pBdr>'
        : '';
    final boldXml = bold ? '<w:b/>' : '';
    return '''
<w:p>
  <w:pPr>
    <w:jc w:val="$align"/>
    <w:spacing w:after="$spaceAfter"/>
    $borderXml
  </w:pPr>
  <w:r>
    <w:rPr>
      $boldXml
      <w:color w:val="$color"/>
      <w:sz w:val="$fontSizeHalfPt"/>
    </w:rPr>
    <w:t xml:space="preserve">${_esc(text)}</w:t>
  </w:r>
</w:p>''';
  }

  static String _cell(
    String text, {
    bool bold = false,
    String fillHex = '',
    String textColor = '111827',
  }) {
    final shdXml = fillHex.isNotEmpty
        ? '<w:shd w:val="clear" w:color="auto" w:fill="$fillHex"/>'
        : '';
    final boldXml = bold ? '<w:b/>' : '';
    return '''
<w:tc>
  <w:tcPr>
    $shdXml
    <w:tcMar>
      <w:top w:w="80" w:type="dxa"/>
      <w:bottom w:w="80" w:type="dxa"/>
      <w:left w:w="100" w:type="dxa"/>
      <w:right w:w="100" w:type="dxa"/>
    </w:tcMar>
  </w:tcPr>
  <w:p>
    <w:pPr><w:spacing w:after="0"/></w:pPr>
    <w:r>
      <w:rPr>
        $boldXml
        <w:color w:val="$textColor"/>
        <w:sz w:val="19"/>
      </w:rPr>
      <w:t xml:space="preserve">${_esc(text)}</w:t>
    </w:r>
  </w:p>
</w:tc>''';
  }

  static String _tableWrapper(List<String> rows) {
    return '''
<w:tbl>
  <w:tblPr>
    <w:tblW w:w="5000" w:type="pct"/>
    <w:tblBorders>
      <w:top w:val="single" w:sz="4" w:space="0" w:color="9CA3AF"/>
      <w:left w:val="single" w:sz="4" w:space="0" w:color="9CA3AF"/>
      <w:bottom w:val="single" w:sz="4" w:space="0" w:color="9CA3AF"/>
      <w:right w:val="single" w:sz="4" w:space="0" w:color="9CA3AF"/>
      <w:insideH w:val="single" w:sz="4" w:space="0" w:color="D1D5DB"/>
      <w:insideV w:val="single" w:sz="4" w:space="0" w:color="D1D5DB"/>
    </w:tblBorders>
  </w:tblPr>
  ${rows.join('\n')}
</w:tbl>''';
  }

  // Tabel 2 kolom tanpa garis untuk tanda tangan kiri & kanan bawah
  static String _signatureTable(ProjectModel project) {
    return '''
<w:tbl>
  <w:tblPr>
    <w:tblW w:w="5000" w:type="pct"/>
    <w:tblBorders>
      <w:top w:val="none" w:sz="0" w:space="0" w:color="auto"/>
      <w:left w:val="none" w:sz="0" w:space="0" w:color="auto"/>
      <w:bottom w:val="none" w:sz="0" w:space="0" w:color="auto"/>
      <w:right w:val="none" w:sz="0" w:space="0" w:color="auto"/>
      <w:insideH w:val="none" w:sz="0" w:space="0" w:color="auto"/>
      <w:insideV w:val="none" w:sz="0" w:space="0" w:color="auto"/>
    </w:tblBorders>
  </w:tblPr>
  <w:tr>
    <w:tc>
      <w:tcPr><w:tcW w:w="2500" w:type="pct"/></w:tcPr>
      ${_p('Dibuat Oleh,', fontSizeHalfPt: 20, align: 'center', spaceAfter: 20)}
      ${_p('Admin / Pelaksana Lapangan', fontSizeHalfPt: 20, align: 'center', spaceAfter: 560)}
      ${_p('( ........................................ )', fontSizeHalfPt: 20, align: 'center', spaceAfter: 20)}
    </w:tc>
    <w:tc>
      <w:tcPr><w:tcW w:w="2500" w:type="pct"/></w:tcPr>
      ${_p('Mengetahui & Menyetujui,', fontSizeHalfPt: 20, align: 'center', spaceAfter: 20)}
      ${_p('Direktur ${project.contractorName}', fontSizeHalfPt: 20, align: 'center', spaceAfter: 560)}
      ${_p('( ${project.directorName} )', bold: true, fontSizeHalfPt: 20, align: 'center', spaceAfter: 20)}
    </w:tc>
  </w:tr>
</w:tbl>''';
  }

  static String _buildDocumentXml(ProjectModel project, String dateStr) {
    final budgetRows = <String>[
      '<w:tr>${_cell('Pos Biaya / Kategori', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('RAB Kontrak', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Aktual Keluar', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Sisa Dana', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Status', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}</w:tr>',
      ...project.budgetItems.map(
        (b) =>
            '<w:tr>${_cell(b.category)}${_cell(formatRupiah(b.rabAmount))}${_cell(formatRupiah(b.actualSpent))}${_cell(formatRupiah(b.remaining))}${_cell('${b.statusLabel} (${b.usagePercent.toStringAsFixed(0)}%)', bold: b.usagePercent >= 80)}</w:tr>',
      ),
      '<w:tr>${_cell('TOTAL KESELURUHAN', bold: true, fillHex: 'E5E7EB')}${_cell(formatRupiah(project.totalRab), bold: true, fillHex: 'E5E7EB')}${_cell(formatRupiah(project.totalSpent), bold: true, fillHex: 'E5E7EB')}${_cell(formatRupiah(project.totalRemaining), bold: true, fillHex: 'E5E7EB')}${_cell('-', bold: true, fillHex: 'E5E7EB')}</w:tr>',
    ];

    final taskRows = <String>[
      '<w:tr>${_cell('Item Pekerjaan', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Jadwal', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Target', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Aktual', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Selisih', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}${_cell('Status', bold: true, fillHex: '1E3A8A', textColor: 'FFFFFF')}</w:tr>',
      ...project.workTasks.map(
        (t) =>
            '<w:tr>${_cell(t.title)}${_cell(formatTanggalIndo(t.deadlineDate))}${_cell('${t.expectedProgressByDate.toStringAsFixed(0)}%')}${_cell('${t.effectiveProgress.toStringAsFixed(0)}%')}${_cell('${t.variance >= 0 ? "+" : ""}${t.variance.toStringAsFixed(0)}%')}${_cell(t.statusLabel, bold: t.isOverdue || t.statusLabel == 'Terlambat')}</w:tr>',
      ),
    ];

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    ${_p(project.contractorName.toUpperCase(), bold: true, fontSizeHalfPt: 30, color: '1E3A8A', spaceAfter: 30)}
    ${_p(project.companyAddress, fontSizeHalfPt: 20, color: '374151', spaceAfter: 20)}
    ${_p('NPWP: ${project.npwp}', fontSizeHalfPt: 18, color: '6B7280', bottomBorder: true, spaceAfter: 200)}

    ${_p('LAPORAN PENGENDALIAN ANGGARAN (RAB) & PROGRES PROYEK', bold: true, fontSizeHalfPt: 24, align: 'center', spaceAfter: 180)}

    ${_p('Nama Paket Proyek : ${project.projectName}', bold: true, fontSizeHalfPt: 20, spaceAfter: 40)}
    ${_p('Kontraktor Pelaksana : ${project.contractorName}', fontSizeHalfPt: 20, spaceAfter: 40)}
    ${_p('Lokasi Pekerjaan : ${project.location}', fontSizeHalfPt: 20, spaceAfter: 40)}
    ${_p('Tanggal Cetak : $dateStr', fontSizeHalfPt: 20, spaceAfter: 40)}
    ${_p('Status Proyek : ${project.isCompleted ? "SELESAI" : "SEDANG BERJALAN"}', fontSizeHalfPt: 20, spaceAfter: 200)}

    ${_p('A. REKAPITULASI ANGGARAN (RAB) VS PENGELUARAN AKTUAL', bold: true, fontSizeHalfPt: 22, color: '1E3A8A', spaceAfter: 80)}
    ${_tableWrapper(budgetRows)}
    ${_p('', spaceAfter: 180)}

    ${_p('B. EVALUASI JADWAL & PROGRES FISIK LAPANGAN', bold: true, fontSizeHalfPt: 22, color: '1E3A8A', spaceAfter: 80)}
    ${_tableWrapper(taskRows)}
    ${_p('', spaceAfter: 280)}

    ${_signatureTable(project)}
  </w:body>
</w:document>''';
  }
}
