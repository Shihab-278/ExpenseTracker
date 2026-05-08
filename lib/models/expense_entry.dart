import 'package:flutter/material.dart';

// ─── Category enum ───────────────────────────────────────────────────────────

enum ExpenseCategory {
  transport,
  medicine,
  food,
  shopping,
  others,
}

extension ExpenseCategoryExt on ExpenseCategory {
  String get label {
    switch (this) {
      case ExpenseCategory.transport:
        return 'Transport';
      case ExpenseCategory.medicine:
        return 'Medicine';
      case ExpenseCategory.food:
        return 'Food';
      case ExpenseCategory.shopping:
        return 'Shopping';
      case ExpenseCategory.others:
        return 'Others';
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.transport:
        return Icons.directions_bus_outlined;
      case ExpenseCategory.medicine:
        return Icons.medication_outlined;
      case ExpenseCategory.food:
        return Icons.restaurant_outlined;
      case ExpenseCategory.shopping:
        return Icons.shopping_bag_outlined;
      case ExpenseCategory.others:
        return Icons.category_outlined;
    }
  }

  Color get color {
    switch (this) {
      case ExpenseCategory.transport:
        return const Color(0xFF1565C0);
      case ExpenseCategory.medicine:
        return const Color(0xFFC62828);
      case ExpenseCategory.food:
        return const Color(0xFF2E7D32);
      case ExpenseCategory.shopping:
        return const Color(0xFF6A1B9A);
      case ExpenseCategory.others:
        return const Color(0xFF00838F);
    }
  }

  static ExpenseCategory fromString(String s) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.label.toLowerCase() == s.toLowerCase(),
      orElse: () => ExpenseCategory.others,
    );
  }
}

// ─── Model ────────────────────────────────────────────────────────────────────

class ExpenseEntry {
  final String id;
  final DateTime date;
  final ExpenseCategory category;

  // Transport-specific fields
  final int morning;
  final int afternoon;

  // General (non-transport) field
  final int amount;

  final String note;

  ExpenseEntry({
    required this.id,
    required this.date,
    required this.category,
    this.morning = 0,
    this.afternoon = 0,
    this.amount = 0,
    this.note = '',
  });

  bool get isTransport => category == ExpenseCategory.transport;
  int get total => isTransport ? morning + afternoon : amount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String().split('T')[0],
        'category': category.label,
        'morning': morning,
        'afternoon': afternoon,
        'amount': amount,
        'note': note,
      };

  static ExpenseEntry fromJson(Map<String, dynamic> json) {
    final cat = ExpenseCategoryExt.fromString(
        (json['category'] as String?) ?? 'Transport');
    return ExpenseEntry(
      id: (json['id'] as String?) ?? '',
      date: DateTime.parse(json['date'] as String),
      category: cat,
      morning: (json['morning'] as num?)?.toInt() ?? 0,
      afternoon: (json['afternoon'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      note: (json['note'] as String?) ?? '',
    );
  }

  ExpenseEntry copyWith({
    String? id,
    DateTime? date,
    ExpenseCategory? category,
    int? morning,
    int? afternoon,
    int? amount,
    String? note,
  }) {
    return ExpenseEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      category: category ?? this.category,
      morning: morning ?? this.morning,
      afternoon: afternoon ?? this.afternoon,
      amount: amount ?? this.amount,
      note: note ?? this.note,
    );
  }

  /// Generates a stable ID for Transport (one per day), unique for others.
  static String generateId(DateTime date, ExpenseCategory category) {
    final dateStr = date.toIso8601String().split('T')[0];
    if (category == ExpenseCategory.transport) {
      return '${dateStr}_transport';
    }
    return '${dateStr}_${category.label.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}';
  }
}
