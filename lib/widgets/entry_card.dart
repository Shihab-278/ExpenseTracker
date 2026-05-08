import 'package:flutter/material.dart';
import '../models/expense_entry.dart';

class EntryCard extends StatelessWidget {
  final ExpenseEntry entry;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const EntryCard({
    super.key,
    required this.entry,
    this.onEdit,
    this.onDelete,
  });

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cat = entry.category;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Category color accent bar
            Container(width: 5, color: cat.color),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: category badge + date + action buttons
                    Row(
                      children: [
                        // Category chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: cat.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(cat.icon, size: 12, color: cat.color),
                              const SizedBox(width: 4),
                              Text(cat.label,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: cat.color,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formatDate(entry.date),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: cs.outline),
                          ),
                        ),
                        // Edit / Delete
                        if (onEdit != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: onEdit,
                            color: cs.primary,
                          ),
                        if (onDelete != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: onDelete,
                            color: cs.error,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Amount section
                    if (entry.isTransport) ...[
                      Row(
                        children: [
                          _AmountChip(
                            icon: Icons.wb_sunny_outlined,
                            label: 'Morning',
                            amount: entry.morning,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 8),
                          _AmountChip(
                            icon: Icons.wb_twilight_outlined,
                            label: 'Afternoon',
                            amount: entry.afternoon,
                            color: Colors.deepPurple,
                          ),
                          const Spacer(),
                          _TotalBadge(amount: entry.total, color: cat.color),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Icon(cat.icon, color: cat.color, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            '${entry.amount} BDT',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: cat.color,
                                ),
                          ),
                          const Spacer(),
                          _TotalBadge(amount: entry.total, color: cat.color),
                        ],
                      ),
                    ],

                    // Note
                    if (entry.note.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        entry.note,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: cs.outline),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final int amount;
  final Color color;
  const _AmountChip(
      {required this.icon,
      required this.label,
      required this.amount,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style:
                  TextStyle(fontSize: 9, color: color.withValues(alpha: 0.8))),
          Text('$amount',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold, color: color)),
        ]),
      ]),
    );
  }
}

class _TotalBadge extends StatelessWidget {
  final int amount;
  final Color color;
  const _TotalBadge({required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$amount BDT',
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }
}
