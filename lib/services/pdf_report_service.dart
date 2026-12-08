import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/project_models.dart';

class PdfReportService {
  static Future<void> generateAndPreviewProjectReport({
    required ProjectModel project,
    String? customFileName,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateStr = '${now.day}/${now.month}/${now.year}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return [
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(width: 2, color: PdfColors.blue900),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          project.contractorName.toUpperCase(),
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          project.companyAddress,
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                        pw.Text(
                          'NPWP: ${project.npwp}',
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue50,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      'KONTRAKGUARD ENTERPRISE',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Center(
              child: pw.Text(
                'LAPORAN PENGENDALIAN ANGGARAN (RAB) & PROGRES PROYEK',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow('Nama Paket Proyek', project.projectName),
                  _infoRow('Kontraktor Pelaksana', project.contractorName),
                  _infoRow('Lokasi Pekerjaan', project.location),
                  _infoRow('Tanggal Cetak', dateStr),
                  _infoRow(
                    'Status Proyek',
                    project.isCompleted ? 'SELESAI' : 'SEDANG BERJALAN',
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'A. REKAPITULASI ANGGARAN (RAB) VS PENGELUARAN AKTUAL',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FlexColumnWidth(1.5),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue900),
                  children: [
                    _tableHeader('Pos Biaya / Kategori'),
                    _tableHeader('RAB Kontrak'),
                    _tableHeader('Aktual Keluar'),
                    _tableHeader('Sisa Dana'),
                    _tableHeader('Status'),
                  ],
                ),
                ...project.budgetItems.map(
                  (b) => pw.TableRow(
                    children: [
                      _tableCell(b.category),
                      _tableCell(formatRupiah(b.rabAmount)),
                      _tableCell(formatRupiah(b.actualSpent)),
                      _tableCell(formatRupiah(b.remaining)),
                      _tableCell(
                        '${b.statusLabel} (${b.usagePercent.toStringAsFixed(0)}%)',
                        isBold: b.usagePercent >= 80,
                      ),
                    ],
                  ),
                ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _tableCell('TOTAL KESELURUHAN', isBold: true),
                    _tableCell(formatRupiah(project.totalRab), isBold: true),
                    _tableCell(formatRupiah(project.totalSpent), isBold: true),
                    _tableCell(
                      formatRupiah(project.totalRemaining),
                      isBold: true,
                    ),
                    _tableCell('-', isBold: true),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 18),
            pw.Text(
              'B. EVALUASI JADWAL & PROGRES FISIK LAPANGAN',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(3.2),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(1.3),
                3: const pw.FlexColumnWidth(1.3),
                4: const pw.FlexColumnWidth(1.3),
                5: const pw.FlexColumnWidth(1.4),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue900),
                  children: [
                    _tableHeader('Item Pekerjaan'),
                    _tableHeader('Jadwal'),
                    _tableHeader('Target'),
                    _tableHeader('Aktual'),
                    _tableHeader('Selisih'),
                    _tableHeader('Status'),
                  ],
                ),
                ...project.workTasks.map(
                  (t) => pw.TableRow(
                    children: [
                      _tableCell(t.title),
                      _tableCell(formatTanggalIndo(t.deadlineDate)),
                      _tableCell(
                        '${t.expectedProgressByDate.toStringAsFixed(0)}%',
                      ),
                      _tableCell('${t.effectiveProgress.toStringAsFixed(0)}%'),
                      _tableCell(
                        '${t.variance >= 0 ? "+" : ""}${t.variance.toStringAsFixed(0)}%',
                      ),
                      _tableCell(
                        t.statusLabel,
                        isBold: t.isOverdue || t.statusLabel == 'Terlambat',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 28),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.Text(
                      'Dibuat Oleh,',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'Admin / Pelaksana Lapangan',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 45),
                    pw.Text(
                      '( ........................................ )',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text(
                      'Mengetahui & Menyetujui,',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'Direktur ${project.contractorName}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 45),
                    pw.Text(
                      '( ${project.directorName} )',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    final baseName =
        (customFileName != null && customFileName.trim().isNotEmpty)
        ? customFileName.trim()
        : 'Laporan_${project.contractorName.replaceAll(' ', '_')}';
    final finalPdfName = baseName.toLowerCase().endsWith('.pdf')
        ? baseName
        : '$baseName.pdf';

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: finalPdfName,
    );
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 130,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text(': $value', style: const pw.TextStyle(fontSize: 9.5)),
        ],
      ),
    );
  }

  static pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _tableCell(String text, {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
