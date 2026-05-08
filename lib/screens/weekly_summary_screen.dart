import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/expense_entry.dart';
import '../utils/storage.dart';

class WeeklySummaryScreen extends StatefulWidget {
  const WeeklySummaryScreen({super.key});
  @override
  State<WeeklySummaryScreen> createState() => _WeeklySummaryScreenState();
}

class _WeeklySummaryScreenState extends State<WeeklySummaryScreen> {
  List<ExpenseEntry> _expenses = [];
  bool _loading = true;
  late DateTime _weekStart;
  ExpenseCategory? _selectedCategory; // null = All

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekStart = now.subtract(Duration(days: now.weekday - 1));
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final all = await Storage.loadExpenses();
    if (mounted) {
      setState(() {
        _expenses = all;
        _loading = false;
      });
    }
  }

  DateTime get _weekEnd => _weekStart.add(const Duration(days: 6));

  List<ExpenseEntry> _entriesForDay(DateTime day) {
    return _expenses.where((e) {
      if (e.date.year != day.year ||
          e.date.month != day.month ||
          e.date.day != day.day) {
        return false;
      }
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();
  }

  int _totalForDay(DateTime day) =>
      _entriesForDay(day).fold(0, (s, e) => s + e.total);

  void _prevWeek() =>
      setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));

  void _nextWeek() =>
      setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));

  String _formatDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final days = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    final totals = days.map(_totalForDay).toList();
    final maxVal = totals.fold(0, (a, b) => a > b ? a : b).toDouble();
    final weekTotal = totals.fold(0, (a, b) => a + b);
    final barColor = _selectedCategory?.color ?? cs.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Weekly Summary')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── Week navigator ───────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: _prevWeek),
                      Text(
                        '${_formatDate(_weekStart)} – ${_formatDate(_weekEnd)}',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: _nextWeek),
                    ],
                  ),
                ),

                // ── Category filter chips ────────────────────────────────────
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('All'),
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                      ),
                      ...ExpenseCategory.values.map((cat) {
                        final sel = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            avatar: Icon(cat.icon,
                                size: 14,
                                color: sel ? Colors.white : cat.color),
                            label: Text(cat.label),
                            selected: sel,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                            selectedColor: cat.color,
                            labelStyle: TextStyle(
                                color: sel ? Colors.white : null, fontSize: 12),
                            showCheckmark: false,
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // ── Weekly total chip ────────────────────────────────────────
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      Chip(
                        avatar: Icon(Icons.payments_outlined,
                            size: 16, color: cs.primary),
                        label: Text('Week total: $weekTotal BDT'),
                        backgroundColor: cs.primaryContainer,
                      ),
                    ],
                  ),
                ),

                // ── Bar chart ────────────────────────────────────────────────
                SizedBox(
                  height: 200,
                  child: maxVal == 0
                      ? Center(
                          child: Text('No data this week',
                              style: TextStyle(color: cs.outline)))
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: BarChart(
                            BarChartData(
                              maxY: maxVal * 1.2,
                              barGroups: List.generate(7, (i) {
                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: totals[i].toDouble(),
                                      color: barColor,
                                      width: 18,
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(6)),
                                    ),
                                  ],
                                );
                              }),
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, _) => Text(
                                        dayLabels[v.toInt()],
                                        style: const TextStyle(fontSize: 11)),
                                  ),
                                ),
                                leftTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                              ),
                              borderData: FlBorderData(show: false),
                              gridData: const FlGridData(show: false),
                            ),
                          ),
                        ),
                ),

                const Divider(height: 24),

                // ── Day breakdown list ───────────────────────────────────────
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: 7,
                    itemBuilder: (ctx, i) {
                      final day = days[i];
                      final dayEntries = _entriesForDay(day);
                      final dayTotal = _totalForDay(day);
                      final isToday = day.year == DateTime.now().year &&
                          day.month == DateTime.now().month &&
                          day.day == DateTime.now().day;

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        color: isToday
                            ? cs.primaryContainer.withValues(alpha: 0.4)
                            : null,
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: dayTotal > 0
                                ? barColor.withValues(alpha: 0.15)
                                : cs.surfaceContainerHigh,
                            child: Text(
                              dayLabels[i],
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: dayTotal > 0 ? barColor : cs.outline),
                            ),
                          ),
                          title: Text(_formatDate(day),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500)),
                          trailing: dayTotal > 0
                              ? Chip(
                                  label: Text('$dayTotal BDT',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12)),
                                  backgroundColor:
                                      barColor.withValues(alpha: 0.15),
                                  side: BorderSide.none,
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                )
                              : Text('—', style: TextStyle(color: cs.outline)),
                          children: dayEntries.isEmpty
                              ? [
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text('No entries',
                                        style: TextStyle(color: cs.outline)),
                                  )
                                ]
                              : dayEntries.map((e) {
                                  return ListTile(
                                    dense: true,
                                    leading: Icon(e.category.icon,
                                        color: e.category.color, size: 18),
                                    title: Text(e.category.label),
                                    subtitle: e.note.isNotEmpty
                                        ? Text(e.note,
                                            style: TextStyle(
                                                color: cs.outline,
                                                fontSize: 11))
                                        : null,
                                    trailing: Text(
                                      '${e.total} BDT',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: e.category.color),
                                    ),
                                  );
                                }).toList(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
