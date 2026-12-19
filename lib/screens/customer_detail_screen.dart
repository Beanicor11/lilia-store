import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../models/product.dart';
import '../models/utang_transaction.dart';
import '../services/inventory_service.dart';
import '../services/utang_service.dart';
import '../theme/app_colors.dart';
import '../widgets/store_ui.dart';

class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customer,
    required this.recordedByName,
  });

  final Customer customer;
  final String recordedByName;

  Future<void> _showTransactionModal(
    BuildContext context,
    UtangTransactionType type,
  ) async {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final itemSearchCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    final formKey = GlobalKey<FormState>();

    final isCredit = type == UtangTransactionType.credit;
    List<Product> products = const [];
    if (isCredit) {
      try {
        products = await InventoryService.instance.fetchProducts();
      } catch (_) {
        products = const [];
      }
    }
    if (!context.mounted) return;

    final selectedQty = <String, int>{};
    bool saving = false;

    void syncFromSelection() {
      double total = 0;
      final parts = <String>[];
      for (final p in products) {
        final qty = selectedQty[p.id] ?? 0;
        if (qty > 0) {
          total += p.sellingPrice * qty;
          parts.add('${qty}x ${p.name}');
        }
      }
      if (parts.isNotEmpty) {
        amountCtrl.text = total.toStringAsFixed(2);
        descCtrl.text = parts.join(', ');
      } else {
        amountCtrl.clear();
        descCtrl.clear();
      }
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final query = itemSearchCtrl.text.trim().toLowerCase();
          final matchingProducts = products.where((p) {
            if (query.isEmpty) return (selectedQty[p.id] ?? 0) > 0;
            return p.name.toLowerCase().contains(query);
          }).toList();

          return AlertDialog(
            title: Text(
              isCredit ? 'Record Utang (Credit)' : 'Record Payment / Settlement',
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isCredit && products.isNotEmpty) ...[
                        TextField(
                          controller: itemSearchCtrl,
                          onChanged: (_) => setModalState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Search inventory item',
                            hintText: 'Tap item to add amount automatically…',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      itemSearchCtrl.clear();
                                      setModalState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                        if (matchingProducts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            constraints: const BoxConstraints(maxHeight: 170),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(ctx).dividerColor,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: matchingProducts.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final p = matchingProducts[i];
                                final qty = selectedQty[p.id] ?? 0;
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    qty > 0
                                        ? '${formatPeso(p.sellingPrice)} × $qty = ${formatPeso(p.sellingPrice * qty)} • Stock: ${p.stockQuantity}'
                                        : '${formatPeso(p.sellingPrice)} • Stock: ${p.stockQuantity}',
                                  ),
                                  trailing: qty == 0
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            color: AppColors.primary,
                                          ),
                                          onPressed: () => setModalState(() {
                                            selectedQty[p.id] = 1;
                                            syncFromSelection();
                                          }),
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.remove_circle_outline,
                                                size: 20,
                                              ),
                                              onPressed: () =>
                                                  setModalState(() {
                                                    if (qty <= 1) {
                                                      selectedQty.remove(p.id);
                                                    } else {
                                                      selectedQty[p.id] =
                                                          qty - 1;
                                                    }
                                                    syncFromSelection();
                                                  }),
                                            ),
                                            Text(
                                              '$qty',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.add_circle_outline,
                                                size: 20,
                                                color: AppColors.primary,
                                              ),
                                              onPressed: () =>
                                                  setModalState(() {
                                                    selectedQty[p.id] = qty + 1;
                                                    syncFromSelection();
                                                  }),
                                            ),
                                          ],
                                        ),
                                  onTap: () => setModalState(() {
                                    selectedQty[p.id] = qty + 1;
                                    syncFromSelection();
                                  }),
                                );
                              },
                            ),
                          ),
                        ] else if (query.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'No matching items in inventory.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                      ],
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
                            return 'Enter a valid amount > 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        onChanged: isCredit
                            ? (value) {
                                final parsedQty = <String, int>{};
                                double total = 0;
                                final pattern = RegExp(
                                  r'^\s*(\d+)\s*x\s+(.+?)\s*$',
                                  caseSensitive: false,
                                );
                                for (final part in value.split(',')) {
                                  final m = pattern.firstMatch(part);
                                  if (m == null) continue;
                                  final q = int.tryParse(m.group(1) ?? '') ?? 0;
                                  final name = (m.group(2) ?? '').toLowerCase();
                                  if (q <= 0 || name.isEmpty) continue;
                                  for (final p in products) {
                                    if (p.name.toLowerCase() == name) {
                                      parsedQty[p.id] =
                                          (parsedQty[p.id] ?? 0) + q;
                                      total += p.sellingPrice * q;
                                      break;
                                    }
                                  }
                                }
                                if (parsedQty.isNotEmpty) {
                                  setModalState(() {
                                    selectedQty
                                      ..clear()
                                      ..addAll(parsedQty);
                                    amountCtrl.text = total.toStringAsFixed(2);
                                  });
                                }
                              }
                            : null,
                        decoration: InputDecoration(
                          labelText: isCredit
                              ? 'Items Taken *'
                              : 'Payment Notes (e.g. Partial cash)',
                          helperText: isCredit
                              ? 'Tap + / - above or type e.g. "3x itlog" to auto-compute amount & stock'
                              : null,
                        ),
                        validator: (v) {
                          if (isCredit && (v == null || v.trim().isEmpty)) {
                            return 'List the utang items';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_today_rounded),
                        title: const Text('Transaction Date'),
                        subtitle: Text(formatDateShort(selectedDate)),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate,
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now().add(
                              const Duration(days: 1),
                            ),
                          );
                          if (picked != null) {
                            setModalState(() {
                              selectedDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                selectedDate.hour,
                                selectedDate.minute,
                              );
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setModalState(() => saving = true);
                        try {
                          await UtangService.instance.recordTransaction(
                            customerId: customer.id,
                            type: type,
                            amount: double.parse(amountCtrl.text.trim()),
                            itemsDescription: descCtrl.text.trim().isEmpty
                                ? 'Partial payment'
                                : descCtrl.text.trim(),
                            transactionDate: selectedDate,
                            recordedByName: recordedByName,
                          );

                          if (isCredit && selectedQty.isNotEmpty) {
                            for (final p in products) {
                              final qty = selectedQty[p.id] ?? 0;
                              if (qty > 0) {
                                await InventoryService.instance.adjustStock(
                                  product: p,
                                  delta: -qty,
                                  reason: 'utang',
                                );
                              }
                            }
                          }

                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) {
                            setModalState(() => saving = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('Failed to save: $e')),
                            );
                          }
                        }
                      },
                child: Text(saving ? 'Saving…' : 'Save'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCredit
                ? (selectedQty.isNotEmpty
                      ? 'Utang recorded and stock deducted from inventory.'
                      : 'Utang recorded and balance updated.')
                : 'Payment recorded and balance updated.',
          ),
        ),
      );
    }
  }

  void _showPaidBatchDialog(BuildContext context, _PaidBatch batch) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Paid on ${formatDateTimeShort(batch.paidAt)}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: StoreDataTable(
              columns: const ['Date', 'Type', 'Items / Notes', 'Amount'],
              numericColumns: const {3},
              rows: [
                for (final tx in batch.items)
                  [
                    Text(formatDateTimeShort(tx.transactionDate)),
                    StoreStatusPill(
                      label: tx.isCredit ? 'Utang' : 'Payment',
                      foreground: tx.isCredit
                          ? AppColors.error
                          : AppColors.success,
                      background: tx.isCredit
                          ? AppColors.errorSoft
                          : AppColors.successSoft,
                    ),
                    Text(
                      tx.itemsDescription.isEmpty
                          ? (tx.isCredit ? 'Utang entry' : 'Payment')
                          : tx.itemsDescription,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${tx.isCredit ? '+' : '-'}${formatPeso(tx.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: tx.isCredit
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  _UtangCycles _splitCycles(List<UtangTransaction> txs) {
    final ordered = [...txs]
      ..sort((a, b) => a.transactionDate.compareTo(b.transactionDate));
    final batches = <_PaidBatch>[];
    final current = <UtangTransaction>[];
    double running = 0.0;

    for (final tx in ordered) {
      current.add(tx);
      running += tx.isCredit ? tx.amount : -tx.amount;
      if (running <= 0.005) {
        final totalPaid = current
            .where((t) => t.isPayment)
            .fold<double>(0, (s, t) => s + t.amount);
        batches.add(
          _PaidBatch(
            paidAt: tx.transactionDate,
            totalPaid: totalPaid,
            items: current.reversed.toList(),
          ),
        );
        current.clear();
        running = 0.0;
      }
    }

    return _UtangCycles(
      active: current.reversed.toList(),
      paidBatches: batches.reversed.toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(customer.name)),
      body: StreamBuilder<List<UtangTransaction>>(
        stream: UtangService.instance.watchCustomerTransactions(customer.id),
        builder: (context, snapshot) {
          final txs = snapshot.data ?? [];
          final cycles = _splitCycles(txs);
          final activeTxs = cycles.active;
          final paidBatches = cycles.paidBatches;

          final runningBalance = activeTxs.fold<double>(
            0,
            (sum, tx) => tx.isCredit ? sum + tx.amount : sum - tx.amount,
          );
          final displayBalance = txs.isEmpty
              ? customer.totalBalance
              : (runningBalance < 0 ? 0.0 : runningBalance);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StoreSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Running Total Balance',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatPeso(displayBalance),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: displayBalance > 0
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),
                    if (customer.phone.isNotEmpty || customer.notes.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          [
                            if (customer.phone.isNotEmpty) customer.phone,
                            if (customer.notes.isNotEmpty) customer.notes,
                          ].join(' • '),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _showTransactionModal(
                              context,
                              UtangTransactionType.credit,
                            ),
                            icon: const Icon(Icons.add_shopping_cart_rounded),
                            label: const Text('Add Utang'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showTransactionModal(
                              context,
                              UtangTransactionType.payment,
                            ),
                            icon: const Icon(Icons.payments_outlined),
                            label: const Text('Pay / Settle'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Active Utang',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                const StoreLoadingView(label: 'Loading transactions…')
              else if (activeTxs.isEmpty)
                StoreEmptyState(
                  icon: Icons.check_circle_outline_rounded,
                  title: paidBatches.isNotEmpty
                      ? 'All utang paid'
                      : 'No active utang',
                  subtitle: paidBatches.isNotEmpty
                      ? 'Settled items were moved to Paid History below.'
                      : 'Record an utang item above.',
                )
              else
                StoreSurfaceCard(
                  padding: EdgeInsets.zero,
                  child: StoreDataTable(
                    columns: const ['Date', 'Type', 'Items / Notes', 'Amount'],
                    numericColumns: const {3},
                    rows: [
                      for (final tx in activeTxs)
                        [
                          Text(formatDateTimeShort(tx.transactionDate)),
                          StoreStatusPill(
                            label: tx.isCredit ? 'Utang' : 'Payment',
                            foreground: tx.isCredit
                                ? AppColors.error
                                : AppColors.success,
                            background: tx.isCredit
                                ? AppColors.errorSoft
                                : AppColors.successSoft,
                          ),
                          Text(
                            tx.itemsDescription.isEmpty
                                ? (tx.isCredit ? 'Utang entry' : 'Payment')
                                : tx.itemsDescription,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${tx.isCredit ? '+' : '-'}${formatPeso(tx.amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: tx.isCredit
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              if (paidBatches.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'Paid History (Tap date to view items)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                StoreSurfaceCard(
                  padding: EdgeInsets.zero,
                  child: StoreDataTable(
                    columns: const ['Date Paid', 'Items', 'Total Paid'],
                    numericColumns: const {2},
                    onRowTap: (i) =>
                        _showPaidBatchDialog(context, paidBatches[i]),
                    rows: [
                      for (final batch in paidBatches)
                        [
                          Text(
                            formatDateTimeShort(batch.paidAt),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${batch.items.where((t) => t.isCredit).length} items',
                          ),
                          Text(
                            formatPeso(batch.totalPaid),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PaidBatch {
  const _PaidBatch({
    required this.paidAt,
    required this.totalPaid,
    required this.items,
  });

  final DateTime paidAt;
  final double totalPaid;
  final List<UtangTransaction> items;
}

class _UtangCycles {
  const _UtangCycles({required this.active, required this.paidBatches});

  final List<UtangTransaction> active;
  final List<_PaidBatch> paidBatches;
}
