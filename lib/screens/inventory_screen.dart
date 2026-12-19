import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/inventory_service.dart';
import '../theme/app_colors.dart';
import '../widgets/store_ui.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showProductModal({Product? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final skuCtrl = TextEditingController(text: existing?.sku ?? '');
    final bundleUnitCtrl = TextEditingController(
      text: existing?.bundleUnit ?? 'pack',
    );
    final bundleSizeCtrl = TextEditingController(
      text: (existing?.bundleSize ?? 1).toString(),
    );
    final costCtrl = TextEditingController(
      text: existing != null ? existing.costPrice.toStringAsFixed(2) : '',
    );
    final sellingCtrl = TextEditingController(
      text: existing != null ? existing.sellingPrice.toStringAsFixed(2) : '',
    );
    final stockCtrl = TextEditingController(
      text: (existing?.stockQuantity ?? 0).toString(),
    );
    final thresholdCtrl = TextEditingController(
      text: (existing?.lowStockThreshold ?? 5).toString(),
    );
    String category = existing?.category ?? StoreCategories.generalTindahan;
    DateTime? expirationDate = existing?.expirationDate;
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Add New Product' : 'Edit Product',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Product Name *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Product name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: StoreCategories.all
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: bundleUnitCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Bundle Unit (pack/box/case)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: bundleSizeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Pieces per Bundle *',
                          ),
                          validator: (v) {
                            final n = int.tryParse(v ?? '');
                            if (n == null || n < 1) return 'Min 1';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: costCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Actual/Cost Price (₱) *',
                          ),
                          validator: (v) => double.tryParse(v ?? '') == null
                              ? 'Invalid price'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: sellingCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Retail/Selling Price (₱) *',
                          ),
                          validator: (v) => double.tryParse(v ?? '') == null
                              ? 'Invalid price'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Current Stock (pcs) *',
                          ),
                          validator: (v) => int.tryParse(v ?? '') == null
                              ? 'Invalid number'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: thresholdCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Low-Stock Alert At',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Expiration Date (optional)'),
                    subtitle: Text(
                      expirationDate != null
                          ? formatDateShort(expirationDate!)
                          : 'None set',
                    ),
                    trailing: expirationDate != null
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () =>
                                setModalState(() => expirationDate = null),
                          )
                        : null,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate:
                            expirationDate ??
                            DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setModalState(() => expirationDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      await InventoryService.instance.upsertProduct(
                        id: existing?.id,
                        name: nameCtrl.text,
                        sku: skuCtrl.text,
                        category: category,
                        bundleUnit: bundleUnitCtrl.text,
                        bundleSize: int.parse(bundleSizeCtrl.text.trim()),
                        costPrice: double.parse(costCtrl.text.trim()),
                        sellingPrice: double.parse(sellingCtrl.text.trim()),
                        stockQuantity: int.parse(stockCtrl.text.trim()),
                        lowStockThreshold:
                            int.tryParse(thresholdCtrl.text.trim()) ?? 5,
                        expirationDate: expirationDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: Text(existing == null ? 'Add Product' : 'Save Changes'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Product added to inventory.' : 'Product updated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['All', ...StoreCategories.all];
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Search products or bundles…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final cat = categories[i];
                      return ChoiceChip(
                        label: Text(cat),
                        selected: _selectedCategory == cat,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: InventoryService.instance.watchProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const StoreLoadingView(label: 'Loading inventory…');
                }
                final products = (snapshot.data ?? []).where((p) {
                  if (_selectedCategory != 'All' &&
                      p.category != _selectedCategory) {
                    return false;
                  }
                  if (_query.isNotEmpty &&
                      !p.name.toLowerCase().contains(_query)) {
                    return false;
                  }
                  return true;
                }).toList();

                if (products.isEmpty) {
                  return StoreEmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products found',
                    subtitle:
                        'Add products with bundle sizes, cost/retail prices, and stock levels.',
                    action: FilledButton.icon(
                      onPressed: () => _showProductModal(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Product'),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final p = products[index];
                    return StoreSurfaceCard(
                      onTap: () => _showProductModal(existing: p),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                formatPeso(p.sellingPrice),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${p.category} • ${p.bundleUnit} of ${p.bundleSize} pcs • Cost: ${formatPeso(p.costPrice)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              StoreStatusPill(
                                label: 'Stock: ${p.stockQuantity} pcs',
                                foreground: p.isLowStock
                                    ? AppColors.error
                                    : AppColors.success,
                                background: p.isLowStock
                                    ? AppColors.errorSoft
                                    : AppColors.successSoft,
                              ),
                              if (p.isExpired)
                                const StoreStatusPill(
                                  label: 'EXPIRED',
                                  foreground: AppColors.error,
                                  background: AppColors.errorSoft,
                                )
                              else if (p.isExpiringSoon)
                                StoreStatusPill(
                                  label:
                                      'Exp: ${formatDateShort(p.expirationDate!)}',
                                  foreground: AppColors.warning,
                                  background: AppColors.warningSoft,
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () => InventoryService.instance
                                    .adjustStock(product: p, delta: -1),
                                child: const Text('-1'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => InventoryService.instance
                                    .adjustStock(product: p, delta: 1),
                                child: const Text('+1'),
                              ),
                              if (p.bundleSize > 1) ...[
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  onPressed: () =>
                                      InventoryService.instance.adjustStock(
                                        product: p,
                                        delta: p.bundleSize,
                                        reason: 'bundle_restock',
                                      ),
                                  child: Text('+1 ${p.bundleUnit} (${p.bundleSize})'),
                                ),
                              ],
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
        onPressed: () => _showProductModal(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Product'),
      ),
    );
  }
}
