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
  String weekLabel;
  double targetProgress;
  double actualProgress;
  bool isCompleted;

  WorkTask({
    required this.id,
    required this.title,
    required this.weekLabel,
    required this.targetProgress,
    required this.actualProgress,
    this.isCompleted = false,
  });

  double get effectiveProgress => isCompleted ? 100.0 : actualProgress;

  double get variance => effectiveProgress - targetProgress;

  String get statusLabel {
    if (isCompleted) return 'Selesai';
    if (variance <= -15) return 'Terlambat';
    if (variance < 0) return 'Waspada';
    return 'Normal';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'weekLabel': weekLabel,
        'targetProgress': targetProgress,
        'actualProgress': actualProgress,
        'isCompleted': isCompleted,
      };

  factory WorkTask.fromJson(Map<String, dynamic> json) => WorkTask(
        id: json['id'],
        title: json['title'],
        weekLabel: json['weekLabel'],
        targetProgress: (json['targetProgress'] as num).toDouble(),
        actualProgress: (json['actualProgress'] as num).toDouble(),
        isCompleted: json['isCompleted'] ?? false,
      );
}

class ProjectModel {
  final String id;
  String projectName;
  String contractorName; // Juga dipakai sebagai judul KOP perusahaan
  String location;
  String directorName; // KOP per proyek
  String npwp; // KOP per proyek
  String companyAddress; // KOP per proyek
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

  int get delayedTaskCount =>
      workTasks.where((t) => !t.isCompleted && t.variance < 0).length;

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