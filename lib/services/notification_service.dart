import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/project_models.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);

      await _plugin.initialize(settings: initSettings);

      // Minta izin notifikasi otomatis pada Android 13+
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      _initialized = true;
    } catch (_) {}
  }

  /// Menghasilkan daftar notifikasi REAL-TIME berdasarkan tanggal & jam saat ini
  static List<AppNotificationItem> evaluateRealtimeNotifications(
    List<ProjectModel> projects,
  ) {
    final now = DateTime.now();
    final List<AppNotificationItem> alerts = [];

    for (final project in projects) {
      if (project.isCompleted) continue;

      // 1. Cek Deadline & Keterlambatan Progres per Pekerjaan
      for (final task in project.workTasks) {
        if (task.isCompleted) continue;

        final days = task.daysRemaining;
        final expected = task.expectedProgressByDate.toStringAsFixed(0);
        final actual = task.effectiveProgress.toStringAsFixed(0);

        if (days < 0) {
          alerts.add(
            AppNotificationItem(
              id: 'overdue_${task.id}',
              projectId: project.id,
              projectName: project.projectName,
              contractorName: project.contractorName,
              title: 'DEADLINE TERLEWATI (${days.abs()} Hari)',
              message:
                  '${task.title} jatuh tempo ${formatTanggalIndo(task.deadlineDate)}, progres baru $actual%.',
              timestamp: now,
              isUrgent: true,
            ),
          );
        } else if (days == 0) {
          alerts.add(
            AppNotificationItem(
              id: 'today_${task.id}',
              projectId: project.id,
              projectName: project.projectName,
              contractorName: project.contractorName,
              title: 'DEADLINE HARI INI!',
              message:
                  '${task.title} harus selesai hari ini (${formatTanggalIndo(task.deadlineDate)}). Aktual: $actual%.',
              timestamp: now,
              isUrgent: true,
            ),
          );
        } else if (days <= 3) {
          alerts.add(
            AppNotificationItem(
              id: 'soon_${task.id}',
              projectId: project.id,
              projectName: project.projectName,
              contractorName: project.contractorName,
              title: 'Peringatan H-$days Deadline',
              message:
                  '${task.title} jatuh tempo ${formatTanggalIndo(task.deadlineDate)} (Target ideal $expected%, aktual $actual%).',
              timestamp: now,
              isUrgent: false,
            ),
          );
        } else if (task.variance <= -15) {
          alerts.add(
            AppNotificationItem(
              id: 'lag_${task.id}',
              projectId: project.id,
              projectName: project.projectName,
              contractorName: project.contractorName,
              title: 'Progres Tertinggal dari Jadwal Tanggal',
              message:
                  '${task.title}: Target hari ini $expected%, namun aktual baru $actual%.',
              timestamp: now,
              isUrgent: false,
            ),
          );
        }
      }

      // 2. Cek Pembengkakan Anggaran RAB
      for (final budget in project.budgetItems) {
        if (budget.usagePercent > 100) {
          alerts.add(
            AppNotificationItem(
              id: 'over_${budget.id}',
              projectId: project.id,
              projectName: project.projectName,
              contractorName: project.contractorName,
              title:
                  'OVERBUDGET RAB (${budget.usagePercent.toStringAsFixed(0)}%)',
              message:
                  'Pos ${budget.category} melebihi pagu kontrak sebesar ${formatRupiah(budget.remaining.abs())}.',
              timestamp: now,
              isUrgent: true,
            ),
          );
        } else if (budget.usagePercent >= 80) {
          alerts.add(
            AppNotificationItem(
              id: 'warn_${budget.id}',
              projectId: project.id,
              projectName: project.projectName,
              contractorName: project.contractorName,
              title:
                  'Anggaran Menipis (${budget.usagePercent.toStringAsFixed(0)}%)',
              message:
                  'Pos ${budget.category} tersisa ${formatRupiah(budget.remaining)}.',
              timestamp: now,
              isUrgent: false,
            ),
          );
        }
      }
    }

    alerts.sort((a, b) => (b.isUrgent ? 1 : 0).compareTo(a.isUrgent ? 1 : 0));
    return alerts;
  }

  /// Mengirim notifikasi push lokal ke bilah status Android (v22.3.3 named API)
  static Future<void> pushAndroidSystemAlert(
    List<AppNotificationItem> alerts,
  ) async {
    if (kIsWeb || !_initialized || alerts.isEmpty) return;
    try {
      final top = alerts.first;
      const androidDetails = AndroidNotificationDetails(
        'kontrak_guard_deadlines',
        'Peringatan Deadline & RAB',
        channelDescription:
            'Notifikasi tenggat proyek dan anggaran KontrakGuard',
        importance: Importance.max,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);

      await _plugin.show(
        id: 1001,
        title: 'KontrakGuard (${alerts.length} Peringatan): ${top.title}',
        body: '${top.contractorName} - ${top.message}',
        notificationDetails: details,
      );
    } catch (_) {}
  }
}