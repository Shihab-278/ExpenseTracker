import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense_entry.dart';

class Storage {
  static const String _expensesKey = 'expenses_v2';
  static const String _budgetKey = 'monthly_budget';
  static const String _migratedKey = 'expenses_migrated';

  // ─── Migration from old transport_data ───────────────────────────────────

  static Future<void> _migrateIfNeeded(SharedPreferences prefs) async {
    if (prefs.getBool(_migratedKey) == true) return;
    final legacyRaw = prefs.getString('transport_data');
    if (legacyRaw != null) {
      final Map<String, dynamic> legacyMap = jsonDecode(legacyRaw);
      final list = _rawList(prefs);
      final existingIds = {for (final e in list) e['id'] as String};
      for (final entry in legacyMap.entries) {
        final dateStr = entry.key;
        final data = entry.value as Map<String, dynamic>;
        final id = '${dateStr}_transport';
        if (!existingIds.contains(id)) {
          list.add({
            'id': id,
            'date': dateStr,
            'category': 'Transport',
            'morning': (data['morning'] as num?)?.toInt() ?? 0,
            'afternoon': (data['afternoon'] as num?)?.toInt() ?? 0,
            'amount': 0,
            'note': (data['note'] as String?) ?? '',
          });
        }
      }
      await prefs.setString(_expensesKey, jsonEncode(list));
    }
    await prefs.setBool(_migratedKey, true);
  }

  static List<Map<String, dynamic>> _rawList(SharedPreferences prefs) {
    final raw = prefs.getString(_expensesKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // ─── Expenses ─────────────────────────────────────────────────────────────

  static Future<List<ExpenseEntry>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateIfNeeded(prefs);
    return _rawList(prefs).map(ExpenseEntry.fromJson).toList();
  }

  static Future<void> saveExpense(ExpenseEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateIfNeeded(prefs);
    final list = _rawList(prefs);
    final idx = list.indexWhere((e) => e['id'] == entry.id);
    if (idx >= 0) {
      list[idx] = entry.toJson();
    } else {
      list.add(entry.toJson());
    }
    await prefs.setString(_expensesKey, jsonEncode(list));
  }

  static Future<void> deleteExpense(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = _rawList(prefs);
    list.removeWhere((e) => e['id'] == id);
    await prefs.setString(_expensesKey, jsonEncode(list));
  }

  // ─── Budget ──────────────────────────────────────────────────────────────

  static Future<int> loadBudget() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_budgetKey) ?? 0;
  }

  static Future<void> saveBudget(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_budgetKey, amount);
  }

  // ─── Export ──────────────────────────────────────────────────────────────

  static Future<String> exportJson() async {
    final expenses = await loadExpenses();
    final list = expenses.map((e) => e.toJson()).toList();
    final jsonStr = const JsonEncoder.withIndent('  ').convert(list);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/expense_export.json');
    await file.writeAsString(jsonStr);
    return file.path;
  }

  static Future<String> exportCsv() async {
    final expenses = await loadExpenses();
    final sorted = List<ExpenseEntry>.from(expenses)
      ..sort((a, b) => a.date.compareTo(b.date));
    final buffer = StringBuffer();
    buffer.writeln(
        'Date,Category,Morning (BDT),Afternoon (BDT),Amount (BDT),Total (BDT),Note');
    for (final e in sorted) {
      final dateStr = e.date.toIso8601String().split('T')[0];
      final note = e.note.replaceAll(',', ';');
      buffer.writeln(
          '$dateStr,${e.category.label},${e.morning},${e.afternoon},${e.amount},${e.total},$note');
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/expense_export.csv');
    await file.writeAsString(buffer.toString());
    return file.path;
  }

  // ─── Import ──────────────────────────────────────────────────────────────

  static Future<int> importJson(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) throw Exception('File not found');
    final raw = await file.readAsString();
    final List<dynamic> incoming = jsonDecode(raw);
    final prefs = await SharedPreferences.getInstance();
    final list = _rawList(prefs);
    final existingIds = {for (final e in list) e['id'] as String};
    int count = 0;
    for (final item in incoming) {
      final m = Map<String, dynamic>.from(item as Map);
      final id = m['id'] as String?;
      if (id != null && existingIds.contains(id)) {
        final idx = list.indexWhere((e) => e['id'] == id);
        list[idx] = m;
      } else {
        list.add(m);
      }
      count++;
    }
    await prefs.setString(_expensesKey, jsonEncode(list));
    return count;
  }

  static Future<int> importCsv(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) throw Exception('File not found');
    final lines = await file.readAsLines();
    if (lines.isEmpty) return 0;
    final prefs = await SharedPreferences.getInstance();
    final list = _rawList(prefs);
    int count = 0;
    for (int i = 1; i < lines.length; i++) {
      final parts = lines[i].split(',');
      if (parts.length < 2) continue;
      final dateStr = parts[0].trim();
      final categoryStr = parts.length > 1 ? parts[1].trim() : 'Transport';
      final morning = int.tryParse(parts.length > 2 ? parts[2].trim() : '') ?? 0;
      final afternoon = int.tryParse(parts.length > 3 ? parts[3].trim() : '') ?? 0;
      final amount = int.tryParse(parts.length > 4 ? parts[4].trim() : '') ?? 0;
      final note = parts.length > 6 ? parts[6].trim() : '';
      final cat = ExpenseCategoryExt.fromString(categoryStr);
      final id = cat == ExpenseCategory.transport
          ? '${dateStr}_transport'
          : '${dateStr}_${categoryStr.toLowerCase()}_$i';
      final entry = {
        'id': id,
        'date': dateStr,
        'category': categoryStr,
        'morning': morning,
        'afternoon': afternoon,
        'amount': amount,
        'note': note,
      };
      final idx = list.indexWhere((e) => e['id'] == id);
      if (idx >= 0) {
        list[idx] = entry;
      } else {
        list.add(entry);
      }
      count++;
    }
    await prefs.setString(_expensesKey, jsonEncode(list));
    return count;
  }
}
