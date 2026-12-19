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

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  children: [
                    StoreSurfaceCard(
                      padding: EdgeInsets.zero,
                      child: StoreDataTable(
                        columns: const [
                          'Customer Name',
                          'Phone',
                          'Last Activity',
                          'Balance',
                          'Status',
                        ],
                        numericColumns: const {3},
                        onRowTap: (i) {
                          final customer = filtered[i];
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomerDetailScreen(
                                customer: customer,
                                recordedByName: widget.recordedByName,
                              ),
                            ),
                          );
                        },
                        rows: [
                          for (final customer in filtered)
                            [
                              Text(
                                customer.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                customer.phone.isEmpty ? '—' : customer.phone,
                              ),
                              Text(
                                customer.lastTransactionAt != null
                                    ? formatDateShort(
                                        customer.lastTransactionAt!,
                                      )
                                    : 'No transactions',
                              ),
                              Text(
                                formatPeso(customer.totalBalance),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: customer.hasActiveUtang
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                              StoreStatusPill(
                                label: customer.hasActiveUtang
                                    ? 'Owed'
                                    : 'Settled',
                                foreground: customer.hasActiveUtang
                                    ? AppColors.error
                                    : AppColors.success,
                                background: customer.hasActiveUtang
                                    ? AppColors.errorSoft
                                    : AppColors.successSoft,
                              ),
                            ],
                        ],
                      ),
                    ),
                  ],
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
