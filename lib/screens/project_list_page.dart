import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/project_models.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import 'dashboard_page.dart';
import 'login_page.dart';

class ProjectListPage extends StatefulWidget {
  final AppUser currentUser;

  const ProjectListPage({super.key, required this.currentUser});

  @override
  State<ProjectListPage> createState() => _ProjectListPageState();
}

class _ProjectListPageState extends State<ProjectListPage> {
  static const String _storageKey = 'kontrak_guard_projects_v5';

  late List<ProjectModel> _projects;
  List<AppNotificationItem> _notifications = [];
  bool _isDirectorMode = true;

  @override
  void initState() {
    super.initState();
    _projects = _defaultProjects();
    _refreshNotifications(pushSystemAlert: false);
    _loadAllData();
  }

  List<ProjectModel> _defaultProjects() {
    final now = DateTime.now();
    return [
      ProjectModel(
        id: 'P1',
        projectName: 'Pengecoran Jalan Ruas Betung - Sekayu',
        contractorName: 'CV. Agoestien',
        location: 'Kab. Musi Banyuasin, Sumsel',
        directorName: 'H. Agoestien, S.T.',
        npwp: '02.458.912.3-301.000',
        companyAddress: 'Jl. Kol. H. Burlian No. 45, Palembang, Sumsel',
        isCompleted: false,
        budgetItems: [
          BudgetItem(
            id: 'B1',
            category: 'Material Beton Ready Mix K-350',
            rabAmount: 1200000000,
            expenses: [
              ExpenseRecord(
                id: 'E1',
                description: 'Batching Plant Tahap 1 (180 m3)',
                amount: 650000000,
                dateLabel: formatTanggalIndo(now.subtract(const Duration(days: 8))),
              ),
              ExpenseRecord(
                id: 'E2',
                description: 'Batching Plant Tahap 2 (125 m3)',
                amount: 460000000,
                dateLabel: formatTanggalIndo(now.subtract(const Duration(days: 2))),
              ),
            ],
          ),
          BudgetItem(
            id: 'B2',
            category: 'Sewa Truk Mixer & Alat Berat Cor',
            rabAmount: 450000000,
            expenses: [
              ExpenseRecord(
                id: 'E3',
                description: 'Sewa Concrete Pump & Vibrator',
                amount: 250000000,
                dateLabel: formatTanggalIndo(now.subtract(const Duration(days: 6))),
              ),
              ExpenseRecord(
                id: 'E4',
                description: 'Lembur Truk Molen & BBM Solar',
                amount: 225000000,
                dateLabel: formatTanggalIndo(now.subtract(const Duration(days: 1))),
              ),
            ],
          ),
        ],
        workTasks: [
          WorkTask(
            id: 'W101',
            title: 'Pemadatan Lapis Pondasi Agregat (LPA)',
            startDate: now.subtract(const Duration(days: 14)),
            deadlineDate: now.subtract(const Duration(days: 4)),
            actualProgress: 100,
            isCompleted: true,
          ),
          WorkTask(
            id: 'W102',
            title: 'Pengecoran Rigid Pavement Segmen 1',
            startDate: now.subtract(const Duration(days: 8)),
            deadlineDate: now.add(const Duration(days: 2)), // H-2 Deadline!
            actualProgress: 55,
          ),
        ],
      ),
      ProjectModel(
        id: 'P2',
        projectName: 'Peningkatan Jalan Poros & Saluran Drainase',
        contractorName: 'CV. Putra Bersaudara',
        location: 'Kab. Banyuasin, Sumsel',
        directorName: 'Ir. Ahmad Putra',
        npwp: '03.719.440.1-306.000',
        companyAddress: 'Jl. Palembang - Betung Km. 18, Banyuasin, Sumsel',
        isCompleted: false,
        budgetItems: [
          BudgetItem(
            id: 'B201',
            category: 'Material Besi Wiremesh & Bekisting',
            rabAmount: 600000000,
            expenses: [
              ExpenseRecord(
                id: 'E201',
                description: 'Pembelian Wiremesh M8 & Besi Dowel',
                amount: 390000000,
                dateLabel: formatTanggalIndo(now.subtract(const Duration(days: 5))),
              ),
            ],
          ),
        ],
        workTasks: [
          WorkTask(
            id: 'W1',
            title: 'Pembesian & Pemasangan Bekisting Jalan',
            startDate: now.subtract(const Duration(days: 12)),
            deadlineDate: now.subtract(const Duration(days: 2)), // Lewat deadline 2 hari!
            actualProgress: 30,
          ),
          WorkTask(
            id: 'W2',
            title: 'Pengecoran Pondasi & Saluran Drainase',
            startDate: now.subtract(const Duration(days: 5)),
            deadlineDate: now.add(const Duration(days: 10)),
            actualProgress: 35,
          ),
        ],
      ),
    ];
  }

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();
    final rawProjects = prefs.getString(_storageKey);

    if (rawProjects != null) {
      final decoded = jsonDecode(rawProjects) as List;
      setState(() {
        _projects = decoded.map((e) => ProjectModel.fromJson(e)).toList();
      });
    }
    _refreshNotifications(pushSystemAlert: true);
  }

  void _refreshNotifications({required bool pushSystemAlert}) {
    final alerts = NotificationService.evaluateRealtimeNotifications(_projects);
    setState(() {
      _notifications = alerts;
    });
    if (pushSystemAlert && alerts.isNotEmpty) {
      NotificationService.pushAndroidSystemAlert(alerts);
    }
  }

  Future<void> _saveProjects() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_projects.map((p) => p.toJson()).toList()),
    );
    _refreshNotifications(pushSystemAlert: true);
  }

  Future<void> _resetDemo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    setState(() {
      _projects = _defaultProjects();
    });
    _refreshNotifications(pushSystemAlert: false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data dikembalikan ke simulasi real-time.')),
      );
    }
  }

  Future<void> _handleLogout() async {
    await AuthService.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  void _showNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active, color: Color(0xFF1D4ED8)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Notifikasi Real-Time (${_notifications.length})',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    formatTanggalIndo(DateTime.now()),
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
              const Divider(),
              if (_notifications.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text('Semua proyek berjalan tepat waktu & sesuai RAB.'),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: _notifications.length,
                    itemBuilder: (_, idx) {
                      final item = _notifications[idx];
                      return Card(
                        color: item.isUrgent
                            ? Colors.red.shade50
                            : Colors.amber.shade50,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(
                            item.isUrgent
                                ? Icons.alarm_off
                                : Icons.notification_important,
                            color: item.isUrgent
                                ? Colors.red.shade800
                                : Colors.orange.shade800,
                          ),
                          title: Text(
                            '${item.contractorName} • ${item.title}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: item.isUrgent
                                  ? Colors.red.shade900
                                  : Colors.orange.shade900,
                            ),
                          ),
                          subtitle: Text(
                            item.message,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            final targetProj = _projects.firstWhere(
                              (p) => p.id == item.projectId,
                            );
                            _openProject(targetProj);
                          },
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

  Future<void> _openProject(ProjectModel project) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MainDashboardPage(
          project: project,
          isDirectorMode: _isDirectorMode,
          onDataChanged: () {
            _saveProjects();
            setState(() {});
          },
        ),
      ),
    );
    _refreshNotifications(pushSystemAlert: false);
  }

  void _showProjectFormDialog({ProjectModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.projectName ?? '');
    final contractorCtrl =
        TextEditingController(text: existing?.contractorName ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Proyek Baru' : 'Edit Info Proyek'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Proyek Tender (LPSE)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contractorCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Badan Usaha / CV (Judul KOP)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lokasi Proyek',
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
              final pName = nameCtrl.text.trim();
              final cName = contractorCtrl.text.trim();
              final loc = locCtrl.text.trim();
              if (pName.isNotEmpty && cName.isNotEmpty) {
                setState(() {
                  if (existing == null) {
                    _projects.insert(
                      0,
                      ProjectModel(
                        id: 'P${DateTime.now().millisecondsSinceEpoch}',
                        projectName: pName,
                        contractorName: cName,
                        location: loc.isEmpty ? 'Sumatera Selatan' : loc,
                        directorName: widget.currentUser.displayName,
                        budgetItems: [],
                        workTasks: [],
                      ),
                    );
                  } else {
                    existing.projectName = pName;
                    existing.contractorName = cName;
                    existing.location = loc.isEmpty ? 'Sumatera Selatan' : loc;
                  }
                });
                _saveProjects();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteProject(ProjectModel project) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Proyek?'),
        content: Text('Yakin ingin menghapus "${project.projectName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                _projects.removeWhere((p) => p.id == project.id);
              });
              _saveProjects();
              Navigator.pop(ctx);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeProjects = _projects.where((p) => !p.isCompleted).toList();
    final totalAllRab =
        activeProjects.fold(0.0, (sum, p) => sum + p.totalRab);
    final totalAllSpent =
        activeProjects.fold(0.0, (sum, p) => sum + p.totalSpent);
    final totalCriticalItems =
        activeProjects.fold(0, (sum, p) => sum + p.criticalBudgetCount);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Text(
                  'KontrakGuard',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                SizedBox(width: 6),
                Badge(
                  label: Text('ENTERPRISE'),
                  backgroundColor: Color(0xFFD97706),
                ),
              ],
            ),
            Text(
              'Hari ini: ${formatTanggalIndo(DateTime.now())}',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          // LONCENG NOTIFIKASI REAL-TIME DENGAN BADGE ANGKA
          IconButton(
            tooltip: 'Notifikasi Real-Time',
            onPressed: _showNotificationsSheet,
            icon: Badge(
              isLabelVisible: _notifications.isNotEmpty,
              label: Text('${_notifications.length}'),
              child: const Icon(Icons.notifications),
            ),
          ),
          IconButton(
            tooltip: 'Reset Data Simulasi',
            icon: const Icon(Icons.restart_alt),
            onPressed: _resetDemo,
          ),
          IconButton(
            tooltip: 'Keluar Akun Google',
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
          ),
        ],
      ),
      floatingActionButton: _isDirectorMode
          ? FloatingActionButton.extended(
              onPressed: () => _showProjectFormDialog(),
              icon: const Icon(Icons.add_business),
              label: const Text('Proyek Baru'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          // KARTU PROFIL AKUN GOOGLE TERDAFTAR
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFF1E3A8A),
                child: Text(
                  widget.currentUser.displayName.isNotEmpty
                      ? widget.currentUser.displayName[0].toUpperCase()
                      : 'G',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                widget.currentUser.displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: Text(
                'Akun Google: ${widget.currentUser.email}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Chip(
                label: Text('Terdaftar', style: TextStyle(fontSize: 11)),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // SWITCH ROLE (DIREKTUR VS ADMIN LAPANGAN)
          Card(
            color: _isDirectorMode
                ? Colors.indigo.shade50
                : Colors.amber.shade50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _isDirectorMode ? Icons.verified_user : Icons.engineering,
                    color: _isDirectorMode
                        ? Colors.indigo.shade900
                        : Colors.amber.shade900,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isDirectorMode
                              ? 'Akses: Direktur / Pimpinan'
                              : 'Akses: Admin Lapangan',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          _isDirectorMode
                              ? 'Kontrol penuh, atur KOP & Save As dokumen'
                              : 'Hanya input pengeluaran & update progres',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isDirectorMode,
                    onChanged: (val) => setState(() => _isDirectorMode = val),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          if (_isDirectorMode) ...[
            Card(
              color: const Color(0xFF0F172A),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'REKAP KEUANGAN LINTAS PROYEK AKTIF',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatRupiah(totalAllRab),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Total Nilai Kontrak LPSE Berjalan',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const Divider(color: Colors.white24, height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Terpakai: ${formatRupiah(totalAllSpent)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '$totalCriticalItems Pos Biaya Kritis',
                          style: TextStyle(
                            color: totalCriticalItems > 0
                                ? Colors.redAccent
                                : Colors.greenAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          const Text(
            'Daftar Proyek Kontraktor',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._projects.map((project) => _buildProjectCard(project)),
        ],
      ),
    );
  }

  Widget _buildProjectCard(ProjectModel project) {
    final bool hasAlert = !project.isCompleted &&
        (project.criticalBudgetCount > 0 || project.delayedTaskCount > 0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: project.isCompleted ? Colors.grey.shade100 : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openProject(project),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: project.isCompleted
                                ? Colors.teal.shade700
                                : Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            project.contractorName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          project.projectName,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            decoration: project.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        Text(
                          project.location,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isDirectorMode)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'toggle_done') {
                          setState(() {
                            project.isCompleted = !project.isCompleted;
                          });
                          _saveProjects();
                        } else if (value == 'edit') {
                          _showProjectFormDialog(existing: project);
                        } else if (value == 'delete') {
                          _confirmDeleteProject(project);
                        }
                      },
                      itemBuilder: (ctx) => [
                        PopupMenuItem(
                          value: 'toggle_done',
                          child: Text(
                            project.isCompleted
                                ? 'Buka Kembali Proyek'
                                : 'Tandai Proyek Selesai',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit Info Proyek'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Hapus Proyek',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'RAB: ${formatRupiah(project.totalRab)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (project.isCompleted)
                    const Text(
                      'SELESAI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    )
                  else if (hasAlert)
                    Text(
                      '${project.criticalBudgetCount} Biaya Kritis • ${project.delayedTaskCount} Deadline/Telat',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade700,
                      ),
                    )
                  else
                    const Text(
                      'Kondisi Aman',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}