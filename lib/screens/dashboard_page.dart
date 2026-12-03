import 'package:flutter/material.dart';
import '../models/project_models.dart';

class MainDashboardPage extends StatefulWidget {
  final ProjectModel project;
  final VoidCallback onDataChanged;

  const MainDashboardPage({
    super.key,
    required this.project,
    required this.onDataChanged,
  });

  @override
  State<MainDashboardPage> createState() => _MainDashboardPageState();
}

class _MainDashboardPageState extends State<MainDashboardPage> {
  int _selectedIndex = 0;

  ProjectModel get _project => widget.project;

  void _notifyChanged() {
    setState(() {});
    widget.onDataChanged();
  }

  // Urutkan pekerjaan: yang aktif & paling terlambat di atas, yang Selesai di paling bawah
  List<WorkTask> get _prioritizedTasks {
    final sorted = List<WorkTask>.from(_project.workTasks);
    sorted.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.variance.compareTo(b.variance);
    });
    return sorted;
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
                hintText: 'Misal: Uji Lab Kualitas Beton',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: rabCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Pagu Anggaran RAB (Rp)',
                hintText: 'Misal: 75000000',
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
        content: Text(
          'Hapus pos biaya "${item.category}" beserta seluruh riwayat pengeluarannya?',
        ),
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
                hintText: 'Misal: Tambahan 2 Truk Ready Mix',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                hintText: 'Misal: 35000000',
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
                    dateLabel: 'Hari ini',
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
              const Text(
                'Tekan ikon tempat sampah jika ada pengeluaran yang salah input.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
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
  // DIALOG KELOLA PEKERJAAN & PROGRES
  // ==========================================

  void _showWorkTaskDialog({WorkTask? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final weekCtrl =
        TextEditingController(text: existing?.weekLabel ?? 'Minggu ke-4');
    double targetVal = existing?.targetProgress ?? 50;
    double actualVal = existing?.actualProgress ?? 20;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Tambah Jadwal Pekerjaan' : 'Edit Pekerjaan',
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
                    hintText: 'Misal: Pengecoran Rigid Beton Segmen B',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: weekCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Periode Jadwal',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Target Jadwal: ${targetVal.toStringAsFixed(0)}%'),
                Slider(
                  value: targetVal,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  onChanged: (v) => setDialogState(() => targetVal = v),
                ),
                Text('Progres Aktual: ${actualVal.toStringAsFixed(0)}%'),
                Slider(
                  value: actualVal,
                  min: 0,
                  max: 100,
                  divisions: 20,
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
                  final week = weekCtrl.text.trim().isEmpty
                      ? 'Minggu Berjalan'
                      : weekCtrl.text.trim();
                  if (existing == null) {
                    _project.workTasks.add(
                      WorkTask(
                        id: 'W${DateTime.now().millisecondsSinceEpoch}',
                        title: title,
                        weekLabel: week,
                        targetProgress: targetVal,
                        actualProgress: actualVal,
                        isCompleted: actualVal >= 100,
                      ),
                    );
                  } else {
                    existing.title = title;
                    existing.weekLabel = week;
                    existing.targetProgress = targetVal;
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
        ),
      ),
    );
  }

  void _confirmDeleteTask(WorkTask task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Item Pekerjaan?'),
        content: Text('Yakin ingin menghapus "${task.title}" dari jadwal?'),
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
              Text('Target Jadwal: ${task.targetProgress.toStringAsFixed(0)}%'),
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
                if (tempProgress >= 100) {
                  task.isCompleted = true;
                } else {
                  task.isCompleted = false;
                }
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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _project.projectName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              _project.contractorName,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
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
            label: 'Progres',
          ),
        ],
      ),
    );
  }

  Widget? _buildContextFab() {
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
        label: const Text('Pekerjaan'),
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
        .where((t) => !t.isCompleted && t.variance < 0)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
          'Prioritas Tindakan Lapangan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (priorityTasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tidak ada pekerjaan yang tertinggal dari jadwal.'),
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
        if (_project.budgetItems.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Belum ada pos anggaran pada proyek ini. Tekan "+ Pos RAB" untuk menambahkan.',
              ),
            ),
          )
        else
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
  // TAB 3: KONTROL PROGRES PEKERJAAN
  // ==========================================
  Widget _buildProgressTab() {
    final sortedTasks = _prioritizedTasks;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        const Text(
          'Daftar Item Pekerjaan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Pekerjaan paling tertinggal muncul paling atas; yang selesai otomatis turun ke bawah.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        if (sortedTasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Belum ada item pekerjaan. Tekan "+ Pekerjaan" untuk menambahkan.',
              ),
            ),
          )
        else
          ...sortedTasks.map((task) => _buildTaskCard(task, isCompact: false)),
      ],
    );
  }

  Widget _buildTaskCard(WorkTask task, {required bool isCompact}) {
    Color statusColor = Colors.green;
    if (task.statusLabel == 'Selesai') statusColor = Colors.teal;
    if (task.statusLabel == 'Terlambat') statusColor = Colors.red;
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
                if (!isCompact)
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
                        child: Text('Edit Pekerjaan'),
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
            Text(
              'Jadwal: ${task.weekLabel}',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Target: ${task.targetProgress.toStringAsFixed(0)}%'),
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