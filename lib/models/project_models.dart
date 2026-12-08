import 'package:flutter/material.dart';

class AppUser {
  final String id;
  final String displayName;
  final String email;
  final String? photoUrl;

  AppUser({
    required this.id,
    required this.displayName,
    required this.email,
    this.photoUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'],
        displayName: json['displayName'],
        email: json['email'],
        photoUrl: json['photoUrl'],
      );
}

class AppNotificationItem {
  final String id;
  final String projectId;
  final String projectName;
  final String contractorName;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isUrgent; // Merah jika melewati deadline / overbudget

  AppNotificationItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.contractorName,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.isUrgent,
  });
}

class ExpenseRecord {
  final String id;
  String description;
  double amount;
  String dateLabel;

  ExpenseRecord({
    required this.id,
    required this.description,
    required this.amount,
    required this.dateLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'amount': amount,
        'dateLabel': dateLabel,
      };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) => ExpenseRecord(
        id: json['id'],
        description: json['description'],
        amount: (json['amount'] as num).toDouble(),
        dateLabel: json['dateLabel'],
      );
}

class BudgetItem {
  final String id;
  String category;
  double rabAmount;
  final List<ExpenseRecord> expenses;

  BudgetItem({
    required this.id,
    required this.category,
    required this.rabAmount,
    required this.expenses,
  });

  double get actualSpent =>
      expenses.fold(0.0, (sum, item) => sum + item.amount);

  double get remaining => rabAmount - actualSpent;

  double get usagePercent =>
      rabAmount == 0 ? 0 : (actualSpent / rabAmount) * 100;

  String get statusLabel {
    if (usagePercent > 100) return 'Overbudget';
    if (usagePercent >= 80) return 'Waspada';
    return 'Aman';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'rabAmount': rabAmount,
        'expenses': expenses.map((e) => e.toJson()).toList(),
      };

  factory BudgetItem.fromJson(Map<String, dynamic> json) => BudgetItem(
        id: json['id'],
        category: json['category'],
        rabAmount: (json['rabAmount'] as num).toDouble(),
        expenses: (json['expenses'] as List)
            .map((e) => ExpenseRecord.fromJson(e))
            .toList(),
      );
}

class WorkTask {
  final String id;
  String title;
  DateTime startDate;
  DateTime deadlineDate;
  double actualProgress;
  bool isCompleted;

  WorkTask({
    required this.id,
    required this.title,
    required this.startDate,
    required this.deadlineDate,
    required this.actualProgress,
    this.isCompleted = false,
  });

  /// Menghitung target progres ideal (%) secara REAL-TIME berdasarkan tanggal hari ini
  double get expectedProgressByDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(deadlineDate.year, deadlineDate.month, deadlineDate.day);

    if (!today.isAfter(start)) return 0.0;
    if (!today.isBefore(end)) return 100.0;

    final totalDays = end.difference(start).inDays;
    if (totalDays <= 0) return 100.0;

    final elapsedDays = today.difference(start).inDays;
    return ((elapsedDays / totalDays) * 100).clamp(0.0, 100.0);
  }

  /// Menghitung sisa hari menuju deadline secara REAL-TIME
  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(deadlineDate.year, deadlineDate.month, deadlineDate.day);
    return end.difference(today).inDays;
  }

  bool get isOverdue => !isCompleted && daysRemaining < 0;

  String get deadlineCountdownText {
    if (isCompleted) return 'Tuntas sebelum/tepat waktu';
    final days = daysRemaining;
    if (days < 0) return 'Lewat deadline ${days.abs()} hari!';
    if (days == 0) return 'Deadline HARI INI!';
    if (days <= 3) return 'H-$days menuju deadline';
    return 'Sisa $days hari';
  }

  double get effectiveProgress => isCompleted ? 100.0 : actualProgress;

  /// Selisih progres aktual terhadap target ideal tanggal hari ini
  double get variance => effectiveProgress - expectedProgressByDate;

  String get statusLabel {
    if (isCompleted) return 'Selesai';
    if (isOverdue) return 'Lewat Deadline';
    if (variance <= -15 || daysRemaining <= 2) return 'Terlambat';
    if (variance < 0 || daysRemaining <= 5) return 'Waspada';
    return 'Normal';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'startDate': startDate.toIso8601String(),
        'deadlineDate': deadlineDate.toIso8601String(),
        'actualProgress': actualProgress,
        'isCompleted': isCompleted,
      };

  factory WorkTask.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return WorkTask(
      id: json['id'],
      title: json['title'],
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'])
          : now.subtract(const Duration(days: 7)),
      deadlineDate: json['deadlineDate'] != null
          ? DateTime.parse(json['deadlineDate'])
          : now.add(const Duration(days: 7)),
      actualProgress: (json['actualProgress'] as num).toDouble(),
      isCompleted: json['isCompleted'] ?? false,
    );
  }
}

class ProjectModel {
  final String id;
  String projectName;
  String contractorName;
  String location;
  String directorName;
  String npwp;
  String companyAddress;
  bool isCompleted;
  final List<BudgetItem> budgetItems;
  final List<WorkTask> workTasks;

  ProjectModel({
    required this.id,
    required this.projectName,
    required this.contractorName,
    required this.location,
    this.directorName = 'Direktur Utama',
    this.npwp = '02.458.912.3-301.000',
    this.companyAddress = 'Palembang, Sumatera Selatan',
    this.isCompleted = false,
    required this.budgetItems,
    required this.workTasks,
  });

  double get totalRab =>
      budgetItems.fold(0.0, (sum, item) => sum + item.rabAmount);

  double get totalSpent =>
      budgetItems.fold(0.0, (sum, item) => sum + item.actualSpent);

  double get totalRemaining => totalRab - totalSpent;

  int get criticalBudgetCount =>
      budgetItems.where((b) => b.usagePercent >= 80).length;

  int get delayedTaskCount => workTasks
      .where((t) => !t.isCompleted && (t.isOverdue || t.variance < 0))
      .length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectName': projectName,
        'contractorName': contractorName,
        'location': location,
        'directorName': directorName,
        'npwp': npwp,
        'companyAddress': companyAddress,
        'isCompleted': isCompleted,
        'budgetItems': budgetItems.map((b) => b.toJson()).toList(),
        'workTasks': workTasks.map((t) => t.toJson()).toList(),
      };

  factory ProjectModel.fromJson(Map<String, dynamic> json) => ProjectModel(
        id: json['id'],
        projectName: json['projectName'],
        contractorName: json['contractorName'],
        location: json['location'],
        directorName: json['directorName'] ?? 'Direktur Utama',
        npwp: json['npwp'] ?? '02.458.912.3-301.000',
        companyAddress: json['companyAddress'] ?? 'Palembang, Sumatera Selatan',
        isCompleted: json['isCompleted'] ?? false,
        budgetItems: (json['budgetItems'] as List)
            .map((b) => BudgetItem.fromJson(b))
            .toList(),
        workTasks: (json['workTasks'] as List)
            .map((t) => WorkTask.fromJson(t))
            .toList(),
      );
}

String formatRupiah(double amount) {
  final bool isNegative = amount < 0;
  final String digits = amount.abs().toStringAsFixed(0);
  final StringBuffer buffer = StringBuffer();
  int count = 0;

  for (int i = digits.length - 1; i >= 0; i--) {
    buffer.write(digits[i]);
    count++;
    if (count % 3 == 0 && i != 0) {
      buffer.write('.');
    }
  }
  final String formatted = buffer.toString().split('').reversed.join();
  return '${isNegative ? "-" : ""}Rp $formatted';
}

String formatTanggalIndo(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
}