import 'package:flutter/material.dart';
import '../models/expense_entry.dart';
import '../utils/storage.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const HomeScreen({super.key, required this.onToggleTheme});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime selectedDate = DateTime.now();
  ExpenseCategory _selectedCategory = ExpenseCategory.transport;

  // Transport fields
  final morningController = TextEditingController();
  final afternoonController = TextEditingController();

  // General field
  final amountController = TextEditingController();

  // Shared
  final noteController = TextEditingController();

  int _displayTotal = 0;
  int _monthTotal = 0;
  int _budget = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSummary();
    _loadEntryForCurrentSelection();
  }

  @override
  void dispose() {
    morningController.dispose();
    afternoonController.dispose();
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _loadSummary() async {
    final expenses = await Storage.loadExpenses();
    final budget = await Storage.loadBudget();
    final now = DateTime.now();
    final monthSum = expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .fold(0, (sum, e) => sum + e.total);
    if (mounted) {
      setState(() {
        _monthTotal = monthSum;
        _budget = budget;
      });
    }
  }

  Future<void> _loadEntryForCurrentSelection() async {
    // For Transport: auto-fill from existing entry for this date
    // For others: always start blank (multiple entries allowed per day)
    if (_selectedCategory == ExpenseCategory.transport) {
      final expenses = await Storage.loadExpenses();
      final id =
          ExpenseEntry.generateId(selectedDate, ExpenseCategory.transport);
      final existing = expenses.where((e) => e.id == id).firstOrNull;
      if (existing != null && mounted) {
        morningController.text =
            existing.morning > 0 ? existing.morning.toString() : '';
        afternoonController.text =
            existing.afternoon > 0 ? existing.afternoon.toString() : '';
        noteController.text = existing.note;
        _recalcTotal();
        return;
      }
    }
    // Clear form for non-transport or no existing transport entry
    morningController.clear();
    afternoonController.clear();
    amountController.clear();
    noteController.clear();
    if (mounted) setState(() => _displayTotal = 0);
  }

  void _recalcTotal() {
    int t;
    if (_selectedCategory == ExpenseCategory.transport) {
      final m = int.tryParse(morningController.text) ?? 0;
      final a = int.tryParse(afternoonController.text) ?? 0;
      t = m + a;
    } else {
      t = int.tryParse(amountController.text) ?? 0;
    }
    setState(() => _displayTotal = t);
  }

  Future<void> _saveEntry() async {
    setState(() => _saving = true);
    final id = ExpenseEntry.generateId(selectedDate, _selectedCategory);
    final entry = ExpenseEntry(
      id: id,
      date: selectedDate,
      category: _selectedCategory,
      morning: int.tryParse(morningController.text) ?? 0,
      afternoon: int.tryParse(afternoonController.text) ?? 0,
      amount: int.tryParse(amountController.text) ?? 0,
      note: noteController.text.trim(),
    );
    await Storage.saveExpense(entry);
    await _loadSummary();
    setState(() => _saving = false);
    if (!mounted) return;
    // Clear non-transport after save (so next entry is fresh)
    if (_selectedCategory != ExpenseCategory.transport) {
      amountController.clear();
      noteController.clear();
      setState(() => _displayTotal = 0);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 8),
          Text('${_selectedCategory.label} expense saved!'),
        ]),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => selectedDate = picked);
      _loadEntryForCurrentSelection();
    }
  }

  void _onCategoryChanged(ExpenseCategory cat) {
    setState(() => _selectedCategory = cat);
    _loadEntryForCurrentSelection();
  }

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
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bool overBudget = _budget > 0 && _monthTotal > _budget;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Expense Tracker'),
            centerTitle: false,
            actions: [
              IconButton(
                tooltip: 'Toggle Theme',
                icon: const Icon(Icons.brightness_6_outlined),
                onPressed: widget.onToggleTheme,
              ),
              IconButton(
                tooltip: 'Budget',
                icon: const Icon(Icons.account_balance_wallet_outlined),
                onPressed: () => Navigator.pushNamed(context, '/budget')
                    .then((_) => _loadSummary()),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Monthly stats banner ────────────────────────────────────
                _StatsBanner(
                  monthTotal: _monthTotal,
                  budget: _budget,
                  overBudget: overBudget,
                  cs: cs,
                ),
                const SizedBox(height: 20),

                // ── Section header ──────────────────────────────────────────
                Text('Add Expense',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),

                // ── Category selector ───────────────────────────────────────
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ExpenseCategory.values.map((cat) {
                      final selected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          avatar: Icon(cat.icon,
                              size: 16,
                              color: selected ? Colors.white : cat.color),
                          label: Text(cat.label),
                          selected: selected,
                          onSelected: (_) => _onCategoryChanged(cat),
                          selectedColor: cat.color,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : null,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.normal,
                            fontSize: 13,
                          ),
                          checkmarkColor: Colors.white,
                          showCheckmark: false,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),

                // ── Date picker ─────────────────────────────────────────────
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            color: cs.primary, size: 20),
                        const SizedBox(width: 12),
                        Text(_formatDate(selectedDate),
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w500)),
                        const Spacer(),
                        Icon(Icons.arrow_drop_down, color: cs.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ── Input fields (adaptive by category) ─────────────────────
                if (_selectedCategory == ExpenseCategory.transport) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: morningController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _recalcTotal(),
                          decoration: InputDecoration(
                            labelText: 'Morning',
                            prefixIcon: const Icon(Icons.wb_sunny_outlined),
                            suffixText: 'BDT',
                            fillColor: cs.surfaceContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: afternoonController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _recalcTotal(),
                          decoration: InputDecoration(
                            labelText: 'Afternoon',
                            prefixIcon: const Icon(Icons.wb_twilight_outlined),
                            suffixText: 'BDT',
                            fillColor: cs.surfaceContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _recalcTotal(),
                    decoration: InputDecoration(
                      labelText: '${_selectedCategory.label} Amount',
                      prefixIcon: Icon(_selectedCategory.icon),
                      suffixText: 'BDT',
                      fillColor: cs.surfaceContainer,
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // ── Note field ───────────────────────────────────────────────
                TextField(
                  controller: noteController,
                  decoration: InputDecoration(
                    labelText: 'Note (optional)',
                    prefixIcon: const Icon(Icons.notes_outlined),
                    fillColor: cs.surfaceContainer,
                  ),
                ),
                const SizedBox(height: 20),

                // ── Total + Save ─────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _selectedCategory.color.withValues(alpha: 0.15),
                    border: Border.all(
                        color: _selectedCategory.color.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: _selectedCategory.color)),
                          Text('$_displayTotal BDT',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: _selectedCategory.color,
                                  )),
                        ],
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: _selectedCategory.color),
                        onPressed: _saving ? null : _saveEntry,
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save_alt_outlined),
                        label: const Text('Save'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ── Navigation grid ──────────────────────────────────────────
                Text('Reports',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.6,
                  children: [
                    _NavCard(
                      icon: Icons.list_alt_outlined,
                      label: 'Daily List',
                      color: cs.secondary,
                      onTap: () => Navigator.pushNamed(context, '/daily')
                          .then((_) => _loadSummary()),
                    ),
                    _NavCard(
                      icon: Icons.bar_chart_outlined,
                      label: 'Monthly',
                      color: cs.tertiary,
                      onTap: () => Navigator.pushNamed(context, '/summary')
                          .then((_) => _loadSummary()),
                    ),
                    _NavCard(
                      icon: Icons.calendar_view_week_outlined,
                      label: 'Weekly',
                      color: cs.error,
                      onTap: () => Navigator.pushNamed(context, '/weekly'),
                    ),
                    _NavCard(
                      icon: Icons.import_export_outlined,
                      label: 'Import / Export',
                      color: cs.primary,
                      onTap: () => Navigator.pushNamed(context, '/summary')
                          .then((_) => _loadSummary()),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats Banner ─────────────────────────────────────────────────────────────

class _StatsBanner extends StatelessWidget {
  final int monthTotal;
  final int budget;
  final bool overBudget;
  final ColorScheme cs;
  const _StatsBanner({
    required this.monthTotal,
    required this.budget,
    required this.overBudget,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const months = [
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
    final pct = (budget > 0) ? (monthTotal / budget).clamp(0.0, 1.0) : 0.0;
    final barColor = overBudget ? cs.error : cs.primary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: overBudget
              ? [cs.errorContainer, cs.error.withValues(alpha: 0.6)]
              : [cs.primaryContainer, cs.primary.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_outlined,
                  color:
                      overBudget ? cs.onErrorContainer : cs.onPrimaryContainer,
                  size: 18),
              const SizedBox(width: 6),
              Text(months[now.month - 1],
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: overBudget
                            ? cs.onErrorContainer
                            : cs.onPrimaryContainer,
                      )),
              if (overBudget) ...[
                const SizedBox(width: 8),
                Chip(
                  label: const Text('Over Budget'),
                  backgroundColor: cs.error,
                  labelStyle: TextStyle(color: cs.onError, fontSize: 10),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
              ]
            ],
          ),
          const SizedBox(height: 8),
          Text('$monthTotal BDT',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: overBudget
                        ? cs.onErrorContainer
                        : cs.onPrimaryContainer,
                  )),
          if (budget > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: Colors.white24,
                color: barColor,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 4),
            Text('Budget: $budget BDT',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: overBudget
                          ? cs.onErrorContainer
                          : cs.onPrimaryContainer,
                    )),
          ],
        ],
      ),
    );
  }
}

// ─── Nav Card ─────────────────────────────────────────────────────────────────

class _NavCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _NavCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      )),
            ],
          ),
        ),
      ),
    );
  }
}
