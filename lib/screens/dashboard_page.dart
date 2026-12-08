import 'package:flutter/material.dart';
import '../models/project_models.dart';
import '../services/csv_report_service.dart';
import '../services/notification_service.dart';
import '../services/pdf_report_service.dart';
import '../services/word_report_service.dart';

enum ExportFileFormat { pdf, docx, csv }

class MainDashboardPage extends StatefulWidget {
  final ProjectModel project;
  final bool isDirectorMode;
  final VoidCallback onDataChanged;

  const MainDashboardPage({
    super.key,
    required this.project,
    required this.isDirectorMode,
    required this.onDataChanged,
  });

  @override
  State<MainDashboardPage> createState() => _MainDashboardPageState();
}

class _MainDashboardPageState extends State<MainDashboardPage> {
  int _selectedIndex = 0;
  bool _isExporting = false;

  ProjectModel get _project => widget.project;
  bool get _isDirector => widget.isDirectorMode;

  void _notifyChanged() {
    setState(() {});
    widget.onDataChanged();
  }

  List<WorkTask> get _prioritizedTasks {
    final sorted = List<WorkTask>.from(_project.workTasks);
    sorted.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      if (a.isOverdue != b.isOverdue) {
        return a.isOverdue ? -1 : 1;
      }
      return a.variance.compareTo(b.variance);
    });
    return sorted;
  }

  List<AppNotificationItem> get _projectAlerts =>
      NotificationService.evaluateRealtimeNotifications([_project]);

  void _showProjectAlertsSheet() {
    final alerts = _projectAlerts;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifikasi Proyek (${alerts.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            if (alerts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('Tidak ada peringatan deadline atau anggaran.'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: alerts.length,
                  itemBuilder: (_, idx) {
                    final a = alerts[idx];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        a.isUrgent
                            ? Icons.alarm_off
                            : Icons.notification_important,
                        color: a.isUrgent ? Colors.red : Colors.orange,
                      ),
                      title: Text(
                        a.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(a.message, style: const TextStyle(fontSize: 12)),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // DIALOG SAVE AS (PILIH NAMA & FORMAT FILE)
  // ==========================================

  void _showSaveAsDialog() {
    final defaultName =
        'Laporan_${_project.contractorName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}';
    final fileNameCtrl = TextEditingController(text: defaultName);
    ExportFileFormat selectedFormat = ExportFileFormat.docx;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.save_as, color: Color(0xFF1D4ED8)),
              SizedBox(width: 8),
              Text('Save As (Simpan Dokumen)'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: fileNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama File',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.edit_document),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pilih Format Dokumen:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                _buildFormatOptionTile(
                  title: 'Microsoft Word (.docx)',
                  subtitle: 'Bisa diedit di Word, Google Docs & WPS',
                  icon: Icons.description,
                  iconColor: const Color(0xFF1D4ED8),
                  value: ExportFileFormat.docx,
                  groupValue: selectedFormat,
                  onChanged: (val) =>
                      setDialogState(() => selectedFormat = val),
                ),
                const SizedBox(height: 6),
                _buildFormatOptionTile(
                  title: 'PDF Document (.pdf)',
                  subtitle: 'Siap cetak & lampiran resmi terkunci',
                  icon: Icons.picture_as_pdf,
                  iconColor: Colors.red.shade700,
                  value: ExportFileFormat.pdf,
                  groupValue: selectedFormat,
                  onChanged: (val) =>
                      setDialogState(() => selectedFormat = val),
                ),
                const SizedBox(height: 6),
                _buildFormatOptionTile(
                  title: 'Excel Spreadsheet (.csv)',
                  subtitle: 'Tabel data mentah untuk Microsoft Excel',
                  icon: Icons.table_chart,
                  iconColor: Colors.green.shade700,
                  value: ExportFileFormat.csv,
                  groupValue: selectedFormat,
                  onChanged: (val) =>
                      setDialogState(() => selectedFormat = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () {
                final cleanName = fileNameCtrl.text.trim();
                Navigator.pop(ctx);
                _executeSaveAs(
                  format: selectedFormat,
                  customFileName: cleanName.isEmpty ? defaultName : cleanName,
                );
              },
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatOptionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required ExportFileFormat value,
    required ExportFileFormat groupValue,
    required ValueChanged<ExportFileFormat> onChanged,
  }) {
    final isSelected = value == groupValue;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onChanged(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? const Color(0xFF1D4ED8) : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: isSelected ? const Color(0xFF1D4ED8) : Colors.grey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _executeSaveAs({
    required ExportFileFormat format,
    required String customFileName,
  }) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? (box.localToGlobal(Offset.zero) & box.size)
          : const Rect.fromLTWH(0, 0, 100, 100);

      if (format == ExportFileFormat.pdf) {
        await PdfReportService.generateAndPreviewProjectReport(
          project: _project,
          customFileName: customFileName,
        );
      } else if (format == ExportFileFormat.docx) {
        final savedPath = await WordReportService.generateAndShareWordReport(
          project: _project,
          customFileName: customFileName,
          sharePositionOrigin: origin,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File Word tersimpan:\n$savedPath'),
              backgroundColor: const Color(0xFF1D4ED8),
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else if (format == ExportFileFormat.csv) {
        final savedPath = await CsvReportService.generateAndShareCsvReport(
          project: _project,
          customFileName: customFileName,
          sharePositionOrigin: origin,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File Excel (CSV) tersimpan:\n$savedPath'),
              backgroundColor: const Color(0xFF1D4ED8),
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan dokumen: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Widget _buildSaveAsButton() {
    const primaryBlue = Color(0xFF1D4ED8);
    const darkNavy = Color(0xFF1E3A8A);

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isExporting ? null : _showSaveAsDialog,
        icon: const Icon(Icons.save_as, size: 20),
        label: Text(
          _isExporting
              ? 'Menyimpan Dokumen...'
              : 'Save As... (PDF / Word / Excel)',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return primaryBlue;
            }
            return Colors.white;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return Colors.white;
            }
            return darkNavy;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return const BorderSide(color: primaryBlue, width: 1.5);
            }
            return const BorderSide(color: Color(0xFF94A3B8), width: 1.2);
          }),
          overlayColor: const WidgetStatePropertyAll(Color(0xFF1E40AF)),
        ),
      ),
    );
  }

  // ==========================================
  // DIALOG PENGATURAN KOP PER PROYEK
  // ==========================================

  void _showProjectKopDialog() {
    final compCtrl = TextEditingController(text: _project.contractorName);
    final dirCtrl = TextEditingController(text: _project.directorName);
    final npwpCtrl = TextEditingController(text: _project.npwp);
    final addrCtrl = TextEditingController(text: _project.companyAddress);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pengaturan KOP Dokumen Proyek'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: compCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Badan Usaha (CV / PT)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dirCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Direktur / Penanggung Jawab',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: npwpCtrl,
                decoration: const InputDecoration(
                  labelText: 'NPWP Perusahaan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addrCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alamat Kantor Perusahaan',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (compCtrl.text.trim().isNotEmpty) {
                _project.contractorName = compCtrl.text.trim();
              }
              if (dirCtrl.text.trim().isNotEmpty) {
                _project.directorName = dirCtrl.text.trim();
              }
              _project.npwp = npwpCtrl.text.trim();
              _project.companyAddress = addrCtrl.text.trim();
              _notifyChanged();
              Navigator.pop(ctx);
            },
            child: const Text('Simpan KOP'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DIALOG KELOLA ANGGARAN (RAB & PENGELUARAN)
  // ==========================================

  void _showBudgetCategoryDialog({BudgetItem? existing}) {
    final nameCtrl = TextEditingController(text: existing?.category ?? '');
    final rabCtrl = TextEditingController(
      text: existing != null ? existing.rabAmount.toStringAsFixed(0) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null ? 'Tambah Pos Anggaran (RAB)' : 'Edit Pos Anggaran',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Pos Biaya',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: rabCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Pagu Anggaran RAB (Rp)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final rab = double.tryParse(rabCtrl.text) ?? 0;
              if (name.isNotEmpty && rab > 0) {
                if (existing == null) {
                  _project.budgetItems.add(
                    BudgetItem(
                      id: 'B${DateTime.now().millisecondsSinceEpoch}',
                      category: name,
                      rabAmount: rab,
                      expenses: [],
                    ),
                  );
                } else {
                  existing.category = name;
                  existing.rabAmount = rab;
                }
                _notifyChanged();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteBudget(BudgetItem item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pos RAB?'),
        content: Text('Hapus pos biaya "${item.category}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              _project.budgetItems.removeWhere((b) => b.id == item.id);
              _notifyChanged();
              Navigator.pop(ctx);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showAddExpenseDialog(BudgetItem item) {
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Catat Pengeluaran\n${item.category}',
          style: const TextStyle(fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Keterangan Pengeluaran',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final desc = descCtrl.text.trim().isEmpty
                  ? 'Pengeluaran Lapangan'
                  : descCtrl.text.trim();
              final amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount > 0) {
                item.expenses.add(
                  ExpenseRecord(
                    id: 'E${DateTime.now().millisecondsSinceEpoch}',
                    description: desc,
                    amount: amount,
                    dateLabel: formatTanggalIndo(DateTime.now()),
                  ),
                );
                _notifyChanged();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showExpenseHistorySheet(BudgetItem item) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Riwayat Pengeluaran: ${item.category}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              if (!_isDirector)
                const Text(
                  'Mode Admin Lapangan: Penghapusan riwayat dikunci oleh Direktur.',
                  style: TextStyle(fontSize: 11, color: Colors.orange),
                ),
              const Divider(),
              if (item.expenses.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('Belum ada pengeluaran yang dicatat pada pos ini.'),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: item.expenses.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final exp = item.expenses[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(exp.description),
                        subtitle: Text(exp.dateLabel),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatRupiah(exp.amount),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (_isDirector)
                              IconButton(
                                tooltip: 'Hapus Catatan Ini',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                                onPressed: () {
                                  item.expenses.removeAt(index);
                                  setSheetState(() {});
                                  _notifyChanged();
                                },
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // DIALOG KELOLA PEKERJAAN & DEADLINE REAL-TIME
  // ==========================================

  void _showWorkTaskDialog({WorkTask? existing}) {
    final now = DateTime.now();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    DateTime startDate =
        existing?.startDate ?? now.subtract(const Duration(days: 3));
    DateTime deadlineDate =
        existing?.deadlineDate ?? now.add(const Duration(days: 7));
    double actualVal = existing?.actualProgress ?? 10;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final previewTask = WorkTask(
            id: 'preview',
            title: titleCtrl.text,
            startDate: startDate,
            deadlineDate: deadlineDate,
            actualProgress: actualVal,
          );

          return AlertDialog(
            title: Text(
              existing == null
                  ? 'Tambah Jadwal & Deadline Pekerjaan'
                  : 'Edit Jadwal & Deadline',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Item Pekerjaan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.play_arrow, color: Colors.green),
                    title: const Text('Tanggal Mulai', style: TextStyle(fontSize: 12)),
                    subtitle: Text(
                      formatTanggalIndo(startDate),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: startDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            startDate = picked;
                            if (deadlineDate.isBefore(startDate)) {
                              deadlineDate =
                                  startDate.add(const Duration(days: 1));
                            }
                          });
                        }
                      },
                      child: const Text('Pilih'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.flag, color: Colors.red),
                    title: const Text('Tanggal Deadline', style: TextStyle(fontSize: 12)),
                    subtitle: Text(
                      formatTanggalIndo(deadlineDate),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: deadlineDate,
                          firstDate: startDate,
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() => deadlineDate = picked);
                        }
                      },
                      child: const Text('Pilih'),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Target Progres Otomatis Hari Ini (${formatTanggalIndo(now)}): '
                      '${previewTask.expectedProgressByDate.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Progres Aktual Saat Ini: ${actualVal.toStringAsFixed(0)}%'),
                  Slider(
                    value: actualVal,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    onChanged: (v) => setDialogState(() => actualVal = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isNotEmpty) {
                    if (existing == null) {
                      _project.workTasks.add(
                        WorkTask(
                          id: 'W${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          startDate: startDate,
                          deadlineDate: deadlineDate,
                          actualProgress: actualVal,
                          isCompleted: actualVal >= 100,
                        ),
                      );
                    } else {
                      existing.title = title;
                      existing.startDate = startDate;
                      existing.deadlineDate = deadlineDate;
                      existing.actualProgress = actualVal;
                      if (actualVal >= 100) existing.isCompleted = true;
                    }
                    _notifyChanged();
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteTask(WorkTask task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Item Pekerjaan?'),
        content: Text('Yakin ingin menghapus "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              _project.workTasks.removeWhere((t) => t.id == task.id);
              _notifyChanged();
              Navigator.pop(ctx);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _updateProgressDialog(WorkTask task) {
    double tempProgress = task.effectiveProgress;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Update Progres Aktual\n${task.title}',
            style: const TextStyle(fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Deadline: ${formatTanggalIndo(task.deadlineDate)}'),
              Text(
                'Target Ideal Hari Ini: ${task.expectedProgressByDate.toStringAsFixed(0)}%',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Progres Aktual: ${tempProgress.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Slider(
                value: tempProgress,
                min: 0,
                max: 100,
                divisions: 100,
                label: '${tempProgress.toStringAsFixed(0)}%',
                onChanged: (val) => setDialogState(() => tempProgress = val),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                task.actualProgress = tempProgress;
                task.isCompleted = tempProgress >= 100;
                _notifyChanged();
                Navigator.pop(ctx);
              },
              child: const Text('Perbarui'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // BUILD UTAMA & NAVIGASI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildExecutiveSummaryTab(),
      _buildBudgetTab(),
      _buildProgressTab(),
    ];
    final alertsCount = _projectAlerts.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _project.projectName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_project.contractorName} (${_isDirector ? "Direktur" : "Admin"})',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            tooltip: 'Notifikasi Deadline & Anggaran',
            onPressed: _showProjectAlertsSheet,
            icon: Badge(
              isLabelVisible: alertsCount > 0,
              label: Text('$alertsCount'),
              child: const Icon(Icons.notifications),
            ),
          ),
          if (_isDirector)
            IconButton(
              tooltip: 'Atur KOP Proyek Ini',
              icon: const Icon(Icons.business),
              onPressed: _showProjectKopDialog,
            ),
          IconButton(
            tooltip: 'Save As (PDF / Word / Excel)',
            icon: const Icon(Icons.save_as),
            onPressed: _showSaveAsDialog,
          ),
        ],
      ),
      body: pages[_selectedIndex],
      floatingActionButton: _buildContextFab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Anggaran (RAB)',
          ),
          NavigationDestination(
            icon: Icon(Icons.track_changes_outlined),
            selectedIcon: Icon(Icons.track_changes),
            label: 'Progres & Deadline',
          ),
        ],
      ),
    );
  }

  Widget? _buildContextFab() {
    if (!_isDirector) return null;
    if (_selectedIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _showBudgetCategoryDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Pos RAB'),
      );
    }
    if (_selectedIndex == 2) {
      return FloatingActionButton.extended(
        onPressed: () => _showWorkTaskDialog(),
        icon: const Icon(Icons.add_task),
        label: const Text('Pekerjaan & Deadline'),
      );
    }
    return null;
  }

  // ==========================================
  // TAB 1: RINGKASAN PROYEK INI
  // ==========================================
  Widget _buildExecutiveSummaryTab() {
    final alertBudgets =
        _project.budgetItems.where((b) => b.usagePercent >= 80).toList();
    final priorityTasks = _prioritizedTasks
        .where((t) => !t.isCompleted && (t.isOverdue || t.variance < 0 || t.daysRemaining <= 3))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.domain, color: Color(0xFF1E3A8A)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KOP: ${_project.contractorName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Dir: ${_project.directorName} • NPWP: ${_project.npwp}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isDirector)
                  TextButton(
                    onPressed: _showProjectKopDialog,
                    child: const Text('Atur KOP'),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        _buildSaveAsButton(),
        const SizedBox(height: 18),

        const Text(
          'Peringatan Dini Proyek',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          color: alertBudgets.isEmpty ? Colors.green.shade50 : Colors.red.shade50,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      alertBudgets.isEmpty
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_rounded,
                      color: alertBudgets.isEmpty
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        alertBudgets.isEmpty
                            ? 'Anggaran Aman: Semua Pos di Bawah 80%'
                            : 'Peringatan Biaya: ${alertBudgets.length} Pos Kritis',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: alertBudgets.isEmpty
                              ? Colors.green.shade900
                              : Colors.red.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (alertBudgets.isEmpty)
                  const Text('Belum ada pos pengeluaran yang mendekati batas RAB.')
                else
                  ...alertBudgets.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${b.category}: Terpakai ${b.usagePercent.toStringAsFixed(1)}% (${b.statusLabel})',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Prioritas Deadline & Tindakan Lapangan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (priorityTasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Semua pekerjaan sesuai jadwal tanggal & belum mendekati tenggat.'),
            ),
          )
        else
          ...priorityTasks.map((task) => _buildTaskCard(task, isCompact: true)),
      ],
    );
  }

  // ==========================================
  // TAB 2: KONTROL RAB VS AKTUAL
  // ==========================================
  Widget _buildBudgetTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Card(
          color: Theme.of(context).colorScheme.primary,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_project.contractorName} • ${_project.location}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sisa Anggaran: ${formatRupiah(_project.totalRemaining)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total RAB: ${formatRupiah(_project.totalRab)} | Terpakai: ${formatRupiah(_project.totalSpent)}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._project.budgetItems.map((item) {
          Color badgeColor = Colors.green;
          if (item.statusLabel == 'Overbudget') badgeColor = Colors.red;
          if (item.statusLabel == 'Waspada') badgeColor = Colors.orange;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.category,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          item.statusLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        backgroundColor: badgeColor,
                        padding: EdgeInsets.zero,
                      ),
                      if (_isDirector)
                        PopupMenuButton<String>(
                          onSelected: (val) {
                            if (val == 'edit') {
                              _showBudgetCategoryDialog(existing: item);
                            } else if (val == 'delete') {
                              _confirmDeleteBudget(item);
                            }
                          },
                          itemBuilder: (ctx) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit Pos RAB'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Hapus Pos RAB',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('RAB Kontrak   : ${formatRupiah(item.rabAmount)}'),
                  Text('Aktual Keluar : ${formatRupiah(item.actualSpent)}'),
                  Text(
                    'Sisa Pos Biaya: ${formatRupiah(item.remaining)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: item.remaining < 0 ? Colors.red : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (item.usagePercent / 100).clamp(0.0, 1.0),
                    color: badgeColor,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => _showExpenseHistorySheet(item),
                        icon: const Icon(Icons.receipt_long, size: 18),
                        label: Text('Riwayat (${item.expenses.length})'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _showAddExpenseDialog(item),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Catat Keluar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // TAB 3: KONTROL PROGRES & DEADLINE REAL-TIME
  // ==========================================
  Widget _buildProgressTab() {
    final sortedTasks = _prioritizedTasks;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Text(
          'Evaluasi Jadwal Real-Time (${formatTanggalIndo(DateTime.now())})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Target progres dihitung otomatis berdasarkan tanggal mulai hingga deadline.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        ...sortedTasks.map((task) => _buildTaskCard(task, isCompact: false)),
      ],
    );
  }

  Widget _buildTaskCard(WorkTask task, {required bool isCompact}) {
    Color statusColor = Colors.green;
    if (task.statusLabel == 'Selesai') statusColor = Colors.teal;
    if (task.statusLabel == 'Lewat Deadline' || task.statusLabel == 'Terlambat') {
      statusColor = Colors.red;
    }
    if (task.statusLabel == 'Waspada') statusColor = Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: task.isCompleted ? Colors.grey.shade100 : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      decoration:
                          task.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    task.statusLabel,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: statusColor,
                  padding: EdgeInsets.zero,
                ),
                if (!isCompact && _isDirector)
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showWorkTaskDialog(existing: task);
                      } else if (val == 'delete') {
                        _confirmDeleteTask(task);
                      }
                    },
                    itemBuilder: (ctx) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit Jadwal & Deadline'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Hapus Pekerjaan',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.event, size: 14, color: Colors.black54),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Mulai: ${formatTanggalIndo(task.startDate)} • Deadline: ${formatTanggalIndo(task.deadlineDate)}',
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Status Waktu: ${task.deadlineCountdownText}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: task.isCompleted ? Colors.teal : statusColor,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Target Hari Ini: ${task.expectedProgressByDate.toStringAsFixed(0)}%'),
                Text('Aktual: ${task.effectiveProgress.toStringAsFixed(0)}%'),
                Text(
                  'Selisih: ${task.variance >= 0 ? "+" : ""}${task.variance.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (task.effectiveProgress / 100).clamp(0.0, 1.0),
              color: statusColor,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            if (!isCompact) ...[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      task.isCompleted = !task.isCompleted;
                      if (task.isCompleted) {
                        task.actualProgress = 100;
                      }
                      _notifyChanged();
                    },
                    icon: Icon(
                      task.isCompleted
                          ? Icons.undo
                          : Icons.check_circle_outline,
                      size: 18,
                      color: Colors.teal,
                    ),
                    label: Text(
                      task.isCompleted ? 'Batal Selesai' : 'Tandai Selesai',
                      style: const TextStyle(color: Colors.teal),
                    ),
                  ),
                  if (!task.isCompleted)
                    OutlinedButton.icon(
                      onPressed: () => _updateProgressDialog(task),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Update Progres'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}