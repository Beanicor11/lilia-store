import 'package:flutter/material.dart';
import '../models/daily_sale.dart';
import '../models/product.dart';
import '../services/sales_service.dart';
import '../theme/app_colors.dart';
import '../widgets/store_ui.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key, required this.recordedByName});

  final String recordedByName;

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  Future<void> _showLogSaleDialog() async {
    String category = StoreCategories.generalTindahan;
    DateTime saleDate = DateTime.now();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Log Daily Sale'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Sales Category'),
                  items: StoreCategories.all
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₱) *',
                    prefixText: '₱ ',
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid sale amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_rounded),
                  title: const Text('Sale Date'),
                  subtitle: Text(formatDateShort(saleDate)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: saleDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null) {
                      setModalState(() => saleDate = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await SalesService.instance.logDailySale(
                  saleDate: saleDate,
                  category: category,
                  amount: double.parse(amountCtrl.text.trim()),
                  notes: notesCtrl.text,
                  recordedByName: widget.recordedByName,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Save Sale'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily sale logged and synced.')),
      );
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      body: StreamBuilder<List<DailySale>>(
        stream: SalesService.instance.watchSales(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const StoreLoadingView(label: 'Loading daily sales…');
          }
          final allSales = snapshot.data ?? [];
          final todaySales = allSales.where((s) => _isSameDay(s.saleDate, now));

          double sumCategory(String cat) => todaySales
              .where((s) => s.category == cat)
              .fold<double>(0, (sum, s) => sum + s.amount);

          final iceCreamContainer = sumCategory(
            StoreCategories.iceCreamContainer,
          );
          final aice = sumCategory(StoreCategories.aiceIceCream);
          final tindahan = sumCategory(StoreCategories.generalTindahan);
          final overall = iceCreamContainer + aice + tindahan;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
            children: [
              StoreSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Sales Breakdown (${formatDateShort(now)})",
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatPeso(overall),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const Divider(height: 22),
                    _BreakdownRow(
                      label: StoreCategories.iceCreamContainer,
                      amount: iceCreamContainer,
                    ),
                    const SizedBox(height: 6),
                    _BreakdownRow(
                      label: StoreCategories.aiceIceCream,
                      amount: aice,
                    ),
                    const SizedBox(height: 6),
                    _BreakdownRow(
                      label: StoreCategories.generalTindahan,
                      amount: tindahan,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Recent Sales Entries',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (allSales.isEmpty)
                const StoreEmptyState(
                  icon: Icons.point_of_sale_rounded,
                  title: 'No sales logged yet',
                  subtitle:
                      'Tap "Log Sale" below to record Ice Cream Container, Aice Ice Cream, or General Tindahan sales.',
                )
              else
                ...allSales.take(30).map(
                  (sale) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: StoreSurfaceCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sale.category,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    formatDateShort(sale.saleDate),
                                    if (sale.notes.isNotEmpty) sale.notes,
                                  ].join(' • '),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatPeso(sale.amount),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showLogSaleDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log Sale'),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          formatPeso(amount),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
