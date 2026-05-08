import 'package:flutter/material.dart';
import '../models/expense_entry.dart';
import '../utils/storage.dart';
import '../widgets/entry_card.dart';

class DailyListScreen extends StatefulWidget {
  const DailyListScreen({super.key});
  @override
  State<DailyListScreen> createState() => _DailyListScreenState();
}

class _DailyListScreenState extends State<DailyListScreen> {
  List<ExpenseEntry> _expenses = [];
  bool _loading = true;
  DateTime? _filterStart;
  DateTime? _filterEnd;
  // null = All categories
  ExpenseCategory? _filterCategory;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final expenses = await Storage.loadExpenses();
    if (mounted) {
      setState(() {
        _expenses = expenses;
        _loading = false;
      });
    }
  }

  List<ExpenseEntry> get _filtered {
    final now = DateTime.now();
    return _expenses.where((e) {
      if (_filterStart != null && e.date.isBefore(_filterStart!)) return false;
      if (_filterEnd != null && e.date.isAfter(_filterEnd!)) return false;
      if (_filterStart == null &&
          _filterEnd == null &&
          (e.date.month != now.month || e.date.year != now.year)) {
        return false;
      }
      if (_filterCategory != null && e.category != _filterCategory) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final dateComp = b.date.compareTo(a.date);
        if (dateComp != 0) return dateComp;
        return a.category.index.compareTo(b.category.index);
      });
  }

  Future<void> _deleteEntry(ExpenseEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text('Remove this entry permanently?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await Storage.deleteExpense(entry.id);
      _load();
    }
  }

  Future<void> _editEntry(ExpenseEntry entry) async {
    final morningC = TextEditingController(
        text: entry.morning > 0 ? entry.morning.toString() : '');
    final afternoonC = TextEditingController(
        text: entry.afternoon > 0 ? entry.afternoon.toString() : '');
    final amountC = TextEditingController(
        text: entry.amount > 0 ? entry.amount.toString() : '');
    final noteC = TextEditingController(text: entry.note);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: entry.category.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(entry.category.icon,
                      size: 14, color: entry.category.color),
                  const SizedBox(width: 4),
                  Text(entry.category.label,
                      style: TextStyle(
                          fontSize: 12,
                          color: entry.category.color,
                          fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(width: 10),
              Text('Edit Entry',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      )),
            ]),
            const SizedBox(height: 16),
            if (entry.isTransport) ...[
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: morningC,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Morning', suffixText: 'BDT'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: afternoonC,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Afternoon', suffixText: 'BDT'),
                  ),
                ),
              ]),
            ] else ...[
              TextField(
                controller: amountC,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: '${entry.category.label} Amount',
                    suffixText: 'BDT'),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: noteC,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: entry.category.color),
                onPressed: () async {
                  final updated = entry.copyWith(
                    morning: int.tryParse(morningC.text) ?? 0,
                    afternoon: int.tryParse(afternoonC.text) ?? 0,
                    amount: int.tryParse(amountC.text) ?? 0,
                    note: noteC.text.trim(),
                  );
                  await Storage.saveExpense(updated);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _filterStart != null && _filterEnd != null
          ? DateTimeRange(start: _filterStart!, end: _filterEnd!)
          : null,
    );
    if (range != null) {
      setState(() {
        _filterStart = range.start;
        _filterEnd = range.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final entries = _filtered;
    final total = entries.fold(0, (sum, e) => sum + e.total);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Entries'),
        actions: [
          IconButton(
            tooltip: 'Filter by date range',
            icon: Icon(
              _filterStart != null
                  ? Icons.filter_alt
                  : Icons.filter_alt_outlined,
              color: _filterStart != null ? cs.primary : null,
            ),
            onPressed: _pickDateRange,
          ),
          if (_filterStart != null)
            IconButton(
              tooltip: 'Clear date filter',
              icon: const Icon(Icons.clear),
              onPressed: () => setState(() {
                _filterStart = null;
                _filterEnd = null;
              }),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── Category filter chips ────────────────────────────────────
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    children: [
                      // "All" chip
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('All'),
                          selected: _filterCategory == null,
                          onSelected: (_) =>
                              setState(() => _filterCategory = null),
                        ),
                      ),
                      ...ExpenseCategory.values.map((cat) {
                        final sel = _filterCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            avatar: Icon(cat.icon,
                                size: 14,
                                color: sel ? Colors.white : cat.color),
                            label: Text(cat.label),
                            selected: sel,
                            onSelected: (_) =>
                                setState(() => _filterCategory = cat),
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

                // ── Summary strip ────────────────────────────────────────────
                if (entries.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${entries.length} entries',
                            style: TextStyle(color: cs.onSecondaryContainer)),
                        Text('Total: $total BDT',
                            style: TextStyle(
                                color: cs.onSecondaryContainer,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),

                // ── List ─────────────────────────────────────────────────────
                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_long_outlined,
                                  size: 64, color: cs.outlineVariant),
                              const SizedBox(height: 12),
                              Text('No entries found',
                                  style: TextStyle(color: cs.outline)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 16),
                          itemCount: entries.length,
                          itemBuilder: (ctx, i) => EntryCard(
                            entry: entries[i],
                            onEdit: () => _editEntry(entries[i]),
                            onDelete: () => _deleteEntry(entries[i]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}
