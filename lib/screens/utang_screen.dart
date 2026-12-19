import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../services/utang_service.dart';
import '../theme/app_colors.dart';
import '../widgets/store_ui.dart';
import 'customer_detail_screen.dart';

class UtangScreen extends StatefulWidget {
  const UtangScreen({super.key, required this.recordedByName});

  final String recordedByName;

  @override
  State<UtangScreen> createState() => _UtangScreenState();
}

class _UtangScreenState extends State<UtangScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _onlyActive = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showAddCustomerDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Customer'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Customer Name *'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Customer name is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number (optional)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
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
              await UtangService.instance.createCustomer(
                name: nameCtrl.text,
                phone: phoneCtrl.text,
                notes: notesCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer added to Utang directory.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search customer name quickly…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilterChip(
                      label: const Text('All Customers'),
                      selected: !_onlyActive,
                      onSelected: (_) => setState(() => _onlyActive = false),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('With Balance'),
                      selected: _onlyActive,
                      onSelected: (_) => setState(() => _onlyActive = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Customer>>(
              stream: UtangService.instance.watchCustomers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const StoreLoadingView(label: 'Loading utang records…');
                }
                if (snapshot.hasError) {
                  return StoreEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load customers',
                    subtitle: '${snapshot.error}',
                  );
                }

                final all = snapshot.data ?? [];
                final filtered = all.where((c) {
                  if (_onlyActive && !c.hasActiveUtang) return false;
                  if (_query.isNotEmpty &&
                      !c.name.toLowerCase().contains(_query)) {
                    return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return StoreEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: _query.isNotEmpty
                        ? 'No matching customers'
                        : 'No customers yet',
                    subtitle:
                        'Add a customer to start tracking utang items and partial payments.',
                    action: FilledButton.icon(
                      onPressed: _showAddCustomerDialog,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Add Customer'),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final customer = filtered[index];
                    return StoreSurfaceCard(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CustomerDetailScreen(
                            customer: customer,
                            recordedByName: widget.recordedByName,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: customer.hasActiveUtang
                                ? AppColors.warningSoft
                                : AppColors.successSoft,
                            child: Text(
                              customer.name.isNotEmpty
                                  ? customer.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: customer.hasActiveUtang
                                    ? AppColors.warning
                                    : AppColors.success,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  customer.lastTransactionAt != null
                                      ? 'Last activity: ${formatDateShort(customer.lastTransactionAt!)}'
                                      : 'No transactions yet',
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatPeso(customer.totalBalance),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: customer.hasActiveUtang
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                customer.hasActiveUtang ? 'Owed' : 'Settled',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddCustomerDialog,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('New Customer'),
      ),
    );
  }
}
