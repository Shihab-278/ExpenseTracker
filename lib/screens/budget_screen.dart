import 'package:flutter/material.dart';
import '../utils/storage.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});
  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _controller = TextEditingController();
  int _currentBudget = 0;
  int _spent = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final budget = await Storage.loadBudget();
    final expenses = await Storage.loadExpenses();
    final now = DateTime.now();
    final spent = expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .fold(0, (s, e) => s + e.total);
    if (mounted) {
      setState(() {
        _currentBudget = budget;
        _spent = spent;
        _controller.text = budget > 0 ? budget.toString() : '';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    final amount = int.tryParse(_controller.text.trim()) ?? 0;
    await Storage.saveBudget(amount);
    setState(() => _currentBudget = amount);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Budget saved!'),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final remaining = _currentBudget - _spent;
    final pct =
        _currentBudget > 0 ? (_spent / _currentBudget).clamp(0.0, 1.0) : 0.0;
    final overBudget = _currentBudget > 0 && _spent > _currentBudget;
    final barColor = overBudget ? cs.error : cs.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Budget')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status card
                  if (_currentBudget > 0)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: overBudget
                            ? cs.errorContainer
                            : cs.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            overBudget ? 'Over Budget!' : 'On Track',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: overBudget
                                  ? cs.onErrorContainer
                                  : cs.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _BudgetStat(
                                label: 'Budget',
                                value: '$_currentBudget BDT',
                                cs: cs,
                                overBudget: overBudget,
                              ),
                              _BudgetStat(
                                label: 'Spent',
                                value: '$_spent BDT',
                                cs: cs,
                                overBudget: overBudget,
                              ),
                              _BudgetStat(
                                label: overBudget ? 'Over by' : 'Remaining',
                                value: '${remaining.abs()} BDT',
                                cs: cs,
                                overBudget: overBudget,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: Colors.white30,
                              color: barColor,
                              minHeight: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${(pct * 100).toStringAsFixed(1)}% used',
                            style: TextStyle(
                              fontSize: 11,
                              color: overBudget
                                  ? cs.onErrorContainer
                                  : cs.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 28),
                  Text('Set Monthly Budget',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Monthly budget',
                      suffixText: 'BDT',
                      prefixIcon:
                          const Icon(Icons.account_balance_wallet_outlined),
                      fillColor: cs.surfaceContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save_alt_outlined),
                      label: const Text('Save Budget'),
                    ),
                  ),
                  if (_currentBudget > 0) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          _controller.clear();
                          await Storage.saveBudget(0);
                          setState(() => _currentBudget = 0);
                        },
                        icon: Icon(Icons.delete_outline, color: cs.error),
                        label: Text('Remove Budget',
                            style: TextStyle(color: cs.error)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _BudgetStat extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme cs;
  final bool overBudget;
  const _BudgetStat({
    required this.label,
    required this.value,
    required this.cs,
    required this.overBudget,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = overBudget ? cs.onErrorContainer : cs.onPrimaryContainer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 11, color: textColor.withValues(alpha: 0.7))),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, color: textColor, fontSize: 14)),
      ],
    );
  }
}
