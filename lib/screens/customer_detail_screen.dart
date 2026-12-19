import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../models/utang_transaction.dart';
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
    DateTime selectedDate = DateTime.now();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(
            type == UtangTransactionType.credit
                ? 'Record Utang (Credit)'
                : 'Record Payment / Settlement',
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                  decoration: InputDecoration(
                    labelText: type == UtangTransactionType.credit
                        ? 'Items Taken *'
                        : 'Payment Notes (e.g. Partial cash)',
                  ),
                  validator: (v) {
                    if (type == UtangTransactionType.credit &&
                        (v == null || v.trim().isEmpty)) {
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
                      lastDate: DateTime.now().add(const Duration(days: 1)),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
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
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            type == UtangTransactionType.credit
                ? 'Utang recorded and balance updated.'
                : 'Payment recorded and balance updated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(customer.name)),
      body: StreamBuilder<List<UtangTransaction>>(
        stream: UtangService.instance.watchCustomerTransactions(customer.id),
        builder: (context, snapshot) {
          final txs = snapshot.data ?? [];
          final runningBalance = txs.fold<double>(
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
                'Transaction History',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                const StoreLoadingView(label: 'Loading transactions…')
              else if (txs.isEmpty)
                const StoreEmptyState(
                  icon: Icons.history_rounded,
                  title: 'No transactions yet',
                  subtitle: 'Record an utang item or payment above.',
                )
              else
                ...txs.map(
                  (tx) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: StoreSurfaceCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: tx.isCredit
                                ? AppColors.errorSoft
                                : AppColors.successSoft,
                            child: Icon(
                              tx.isCredit
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 18,
                              color: tx.isCredit
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.itemsDescription.isEmpty
                                      ? (tx.isCredit
                                            ? 'Utang entry'
                                            : 'Payment')
                                      : tx.itemsDescription,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatDateTimeShort(tx.transactionDate),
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
                            '${tx.isCredit ? '+' : '-'}${formatPeso(tx.amount)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: tx.isCredit
                                  ? AppColors.error
                                  : AppColors.success,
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
    );
  }
}
