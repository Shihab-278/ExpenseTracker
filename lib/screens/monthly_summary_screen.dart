import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../models/expense_entry.dart';
import '../utils/storage.dart';

class MonthlySummaryScreen extends StatefulWidget {
  const MonthlySummaryScreen({super.key});
  @override
  State<MonthlySummaryScreen> createState() => _MonthlySummaryScreenState();
}

class _MonthlySummaryScreenState extends State<MonthlySummaryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<ExpenseEntry> _expenses = [];
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _loading = true;
  // null = All categories
  ExpenseCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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

  List<ExpenseEntry> get _monthEntries => _expenses.where((e) {
        if (e.date.month != _selectedMonth || e.date.year != _selectedYear) {
          return false;
        }
        if (_selectedCategory != null && e.category != _selectedCategory) {
          return false;
        }
        return true;
      }).toList();

  void _prevMonth() {
    setState(() {
      if (_selectedMonth == 1) {
        _selectedMonth = 12;
        _selectedYear--;
      } else {
        _selectedMonth--;
      }
    });
  }

  void _nextMonth() {
    setState(() {
      if (_selectedMonth == 12) {
        _selectedMonth = 1;
        _selectedYear++;
      } else {
        _selectedMonth++;
      }
    });
  }

  // ─── Bar chart data ──────────────────────────────────────────────────────

  List<BarChartGroupData> _buildBarGroups() {
    final daysInMonth = DateUtils.getDaysInMonth(_selectedYear, _selectedMonth);
    final allForMonth = _expenses.where(
        (e) => e.date.month == _selectedMonth && e.date.year == _selectedYear);

    return List.generate(daysInMonth, (i) {
      final day = i + 1;
      final dayEntries = allForMonth.where((e) => e.date.day == day).toList();

      if (_selectedCategory == ExpenseCategory.transport) {
        // Two rods: morning and afternoon
        final transport = dayEntries
            .where((e) => e.category == ExpenseCategory.transport)
            .firstOrNull;
        final m = (transport?.morning ?? 0).toDouble();
        final a = (transport?.afternoon ?? 0).toDouble();
        return BarChartGroupData(
          x: day,
          barRods: [
            BarChartRodData(
                toY: m,
                color: Colors.orange,
                width: 5,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(4))),
            BarChartRodData(
                toY: a,
                color: Colors.deepPurple,
                width: 5,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(4))),
          ],
        );
      } else {
        // Single rod: total for selected or all categories
        final filtered = _selectedCategory == null
            ? dayEntries
            : dayEntries.where((e) => e.category == _selectedCategory);
        final total = filtered.fold(0.0, (sum, e) => sum + e.total.toDouble());
        final color =
            _selectedCategory?.color ?? Theme.of(context).colorScheme.primary;
        return BarChartGroupData(
          x: day,
          barRods: [
            BarChartRodData(
              toY: total,
              color: color,
              width: 10,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        );
      }
    });
  }

  // ─── Pie chart data ──────────────────────────────────────────────────────

  List<PieChartSectionData> _buildPieSections(List<ExpenseEntry> entries) {
    if (_selectedCategory == ExpenseCategory.transport) {
      // Morning vs afternoon breakdown
      final morning = entries.fold(0, (s, e) => s + e.morning);
      final afternoon = entries.fold(0, (s, e) => s + e.afternoon);
      final total = morning + afternoon;
      if (total == 0) return [_emptySection()];
      return [
        PieChartSectionData(
          value: morning.toDouble(),
          color: Colors.orange,
          title: '${(morning / total * 100).toStringAsFixed(0)}%',
          radius: 90,
          titleStyle: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
        PieChartSectionData(
          value: afternoon.toDouble(),
          color: Colors.deepPurple,
          title: '${(afternoon / total * 100).toStringAsFixed(0)}%',
          radius: 90,
          titleStyle: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ];
    }

    // Category breakdown
    final Map<ExpenseCategory, int> totals = {};
    for (final e in _expenses.where((e) =>
        e.date.month == _selectedMonth && e.date.year == _selectedYear)) {
      totals[e.category] = (totals[e.category] ?? 0) + e.total;
    }
    final grandTotal = totals.values.fold(0, (a, b) => a + b);
    if (grandTotal == 0) return [_emptySection()];
    return totals.entries.map((entry) {
      final pct = entry.value / grandTotal;
      return PieChartSectionData(
        value: entry.value.toDouble(),
        color: entry.key.color,
        title: '${(pct * 100).toStringAsFixed(0)}%',
        radius: 90,
        titleStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
      );
    }).toList();
  }

  PieChartSectionData _emptySection() => PieChartSectionData(
        value: 1,
        color: Colors.grey.shade300,
        title: 'No data',
        radius: 90,
        titleStyle: const TextStyle(color: Colors.grey, fontSize: 12),
      );

  // ─── Legend ──────────────────────────────────────────────────────────────

  List<Widget> _buildPieLegend() {
    if (_selectedCategory == ExpenseCategory.transport) {
      return const [
        _LegendItem(color: Colors.orange, label: 'Morning'),
        _LegendItem(color: Colors.deepPurple, label: 'Afternoon'),
      ];
    }
    final Map<ExpenseCategory, int> totals = {};
    for (final e in _expenses.where((e) =>
        e.date.month == _selectedMonth && e.date.year == _selectedYear)) {
      totals[e.category] = (totals[e.category] ?? 0) + e.total;
    }
    return totals.entries
        .map((entry) => _LegendItem(
            color: entry.key.color,
            label: '${entry.key.label}: ${entry.value} BDT'))
        .toList();
  }

  // ─── Import / Export sheet ───────────────────────────────────────────────

  void _showImportExportSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _ImportExportSheet(onDone: _load),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];

    final entries = _monthEntries;
    final monthTotal = entries.fold(0, (s, e) => s + e.total);
    final entryCount = entries.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Summary'),
        actions: [
          IconButton(
            tooltip: 'Import / Export',
            icon: const Icon(Icons.import_export_outlined),
            onPressed: _showImportExportSheet,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart_outlined), text: 'Chart'),
            Tab(icon: Icon(Icons.pie_chart_outline), text: 'Breakdown'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── Month navigator ──────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: _prevMonth),
                      Text(
                        '${monthNames[_selectedMonth - 1]} $_selectedYear',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: _nextMonth),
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

                // ── Stats chips ──────────────────────────────────────────────
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      _StatChip(
                          icon: Icons.receipt_outlined,
                          label: '$entryCount entries',
                          color: cs.secondary),
                      const SizedBox(width: 8),
                      _StatChip(
                          icon: Icons.payments_outlined,
                          label: '$monthTotal BDT',
                          color: cs.primary),
                    ],
                  ),
                ),

                // ── Tabs content ─────────────────────────────────────────────
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Bar chart tab
                      _buildBarTab(cs),
                      // Pie / Breakdown tab
                      _buildPieTab(entries),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildBarTab(ColorScheme cs) {
    final groups = _buildBarGroups();
    final maxY = groups
        .expand((g) => g.barRods.map((r) => r.toY))
        .fold(0.0, (a, b) => a > b ? a : b);

    if (maxY == 0) {
      return Center(
          child: Text('No data for this period',
              style: TextStyle(color: cs.outline)));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (_selectedCategory == ExpenseCategory.transport)
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _LegendItem(color: Colors.orange, label: 'Morning'),
              SizedBox(width: 16),
              _LegendItem(color: Colors.deepPurple, label: 'Afternoon'),
            ]),
          const SizedBox(height: 8),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.2,
                barGroups: groups,
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final d = value.toInt();
                        if (d % 5 != 0) return const SizedBox();
                        return Text('$d', style: const TextStyle(fontSize: 10));
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) => Text(
                        value >= 1000
                            ? '${(value / 1000).toStringAsFixed(1)}k'
                            : value.toInt().toString(),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: Colors.black12,
                    strokeWidth: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPieTab(List<ExpenseEntry> entries) {
    final cs = Theme.of(context).colorScheme;
    final sections = _buildPieSections(entries);
    final legend = _buildPieLegend();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            height: 240,
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 40,
                sectionsSpace: 2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...legend,
          const SizedBox(height: 16),
          // Per-category breakdown list
          ...ExpenseCategory.values.map((cat) {
            final catEntries = _expenses.where((e) =>
                e.date.month == _selectedMonth &&
                e.date.year == _selectedYear &&
                e.category == cat);
            final catTotal = catEntries.fold(0, (s, e) => s + e.total);
            if (catTotal == 0) return const SizedBox();
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: cat.color.withValues(alpha: 0.15),
                  child: Icon(cat.icon, color: cat.color, size: 20),
                ),
                title: Text(cat.label),
                subtitle: Text('${catEntries.length} entries',
                    style: TextStyle(color: cs.outline)),
                trailing: Text('$catTotal BDT',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: cat.color)),
              ),
            );
          }).where((w) => w is! SizedBox),
        ],
      ),
    );
  }
}

// ─── Helper Widgets ──────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _StatChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.3)),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

// ─── Import/Export Bottom Sheet ───────────────────────────────────────────────

class _ImportExportSheet extends StatefulWidget {
  final VoidCallback onDone;
  const _ImportExportSheet({required this.onDone});
  @override
  State<_ImportExportSheet> createState() => _ImportExportSheetState();
}

class _ImportExportSheetState extends State<_ImportExportSheet> {
  bool _busy = false;
  String? _statusMsg;

  void _setStatus(String msg) {
    if (mounted) setState(() => _statusMsg = msg);
  }

  Future<void> _exportJson() async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final path = await Storage.exportJson();
      await Share.shareXFiles([XFile(path)], text: 'Expense data (JSON)');
      _setStatus('Done — use the share sheet to save / send the file.');
    } catch (e) {
      _setStatus('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final path = await Storage.exportCsv();
      await Share.shareXFiles([XFile(path)], text: 'Expense data (CSV)');
      _setStatus('Done — use the share sheet to save / send the file.');
    } catch (e) {
      _setStatus('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) {
        _setStatus('No file selected.');
        return;
      }
      final count = await Storage.importJson(result.files.single.path!);
      widget.onDone();
      _setStatus('Imported $count entries from JSON.');
    } catch (e) {
      _setStatus('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importCsv() async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.single.path == null) {
        _setStatus('No file selected.');
        return;
      }
      final count = await Storage.importCsv(result.files.single.path!);
      widget.onDone();
      _setStatus('Imported $count entries from CSV.');
    } catch (e) {
      _setStatus('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Import / Export',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Export → share/save file  •  Import → pick file from phone',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          // Export row
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _exportJson,
                icon: const Icon(Icons.share_outlined),
                label: const Text('Export JSON'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _exportCsv,
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Export CSV'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // Import row
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _importJson,
                icon: const Icon(Icons.upload_file_outlined),
                label: const Text('Import JSON'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _importCsv,
                icon: const Icon(Icons.grid_on_outlined),
                label: const Text('Import CSV'),
              ),
            ),
          ]),
          if (_busy) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_statusMsg != null) ...[
            const SizedBox(height: 16),
            Text(_statusMsg!,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.primary)),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
