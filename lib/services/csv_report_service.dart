import 'dart:convert';
import 'dart:ui';
import '../models/project_models.dart';
import 'file_saver.dart';

class CsvReportService {
  static Future<String> generateAndShareCsvReport({
    required ProjectModel project,
    String? customFileName,
    Rect? sharePositionOrigin,
  }) async {
    final sb = StringBuffer();
    sb.writeln('LAPORAN PENGENDALIAN ANGGARAN & PROGRES PROYEK');
    sb.writeln('Perusahaan,"${project.contractorName}"');
    sb.writeln('Paket Proyek,"${project.projectName}"');
    sb.writeln('Lokasi,"${project.location}"');
    sb.writeln('Direktur,"${project.directorName}"');
    sb.writeln('');

    sb.writeln('A. REKAPITULASI ANGGARAN (RAB)');
    sb.writeln(
      'Pos Biaya,RAB Kontrak,Aktual Keluar,Sisa Dana,Persentase,Status',
    );
    for (final b in project.budgetItems) {
      sb.writeln(
        '"${b.category}",${b.rabAmount.toStringAsFixed(0)},${b.actualSpent.toStringAsFixed(0)},${b.remaining.toStringAsFixed(0)},${b.usagePercent.toStringAsFixed(1)}%,${b.statusLabel}',
      );
    }
    sb.writeln(
      'TOTAL,${project.totalRab.toStringAsFixed(0)},${project.totalSpent.toStringAsFixed(0)},${project.totalRemaining.toStringAsFixed(0)},,',
    );
    sb.writeln('');

    sb.writeln('B. EVALUASI JADWAL & PROGRES FISIK');
    sb.writeln(
      'Item Pekerjaan,Jadwal,Target (%),Aktual (%),Selisih (%),Status',
    );
    sb.writeln(
      'Item Pekerjaan,Deadline,Target Hari Ini (%),Aktual (%),Selisih (%),Status',
    );
    for (final t in project.workTasks) {
      sb.writeln(
        '"${t.title}","${formatTanggalIndo(t.deadlineDate)}",${t.expectedProgressByDate.toStringAsFixed(0)},${t.effectiveProgress.toStringAsFixed(0)},${t.variance.toStringAsFixed(0)},${t.statusLabel}',
      );
    }

    // Tambahkan UTF-8 BOM agar Excel langsung memisahkan kolom dengan rapi
    final bytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(sb.toString())];

    final defaultBase =
        'Laporan_${project.contractorName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}';
    final baseName =
        (customFileName != null && customFileName.trim().isNotEmpty)
        ? customFileName.trim()
        : defaultBase;
    final fileName = baseName.toLowerCase().endsWith('.csv')
        ? baseName
        : '$baseName.csv';

    return await saveAndOpenBytesFile(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'text/csv',
      subject: 'Data Excel CSV - ${project.projectName}',
      text: 'Data tabel proyek ${project.projectName} siap dibuka di Excel.',
      sharePositionOrigin: sharePositionOrigin,
    );
  }
}
