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
    String category =
        existing?.category ??
        (_selectedCategory != 'All'
            ? _selectedCategory
            : StoreCategories.generalTindahan);
    if (existing == null &&
        category == StoreCategories.ice &&
        nameCtrl.text.isEmpty) {
      nameCtrl.text = 'Ice';
    }
    DateTime? expirationDate = existing?.expirationDate;
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isIce = category == StoreCategories.ice;
          return Padding(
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
                      decoration: InputDecoration(
                        labelText: isIce ? 'Ice Name *' : 'Product Name *',
                      ),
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
                        if (v != null) {
                          setModalState(() {
                            category = v;
                            if (existing == null &&
                                v == StoreCategories.ice &&
                                nameCtrl.text.trim().isEmpty) {
                              nameCtrl.text = 'Ice';
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    if (isIce) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: sellingCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Price (₱) *',
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Invalid price'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Number of Ice Made *',
                              ),
                              validator: (v) => int.tryParse(v ?? '') == null
                                  ? 'Invalid number'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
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
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        await InventoryService.instance.upsertProduct(
                          id: existing?.id,
                          name: nameCtrl.text,
                          sku: skuCtrl.text,
                          category: category,
                          bundleUnit: isIce ? 'piece' : bundleUnitCtrl.text,
                          bundleSize: isIce
                              ? 1
                              : int.parse(bundleSizeCtrl.text.trim()),
                          costPrice: isIce
                              ? 0.0
                              : double.parse(costCtrl.text.trim()),
                          sellingPrice: double.parse(sellingCtrl.text.trim()),
                          stockQuantity: int.parse(stockCtrl.text.trim()),
                          lowStockThreshold: isIce
                              ? 0
                              : (int.tryParse(thresholdCtrl.text.trim()) ?? 5),
                          expirationDate: isIce ? null : expirationDate,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      },
                      child: Text(
                        existing == null ? 'Add Product' : 'Save Changes',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  children: [
                    StoreSurfaceCard(
                      padding: EdgeInsets.zero,
                      child: StoreDataTable(
                        columns: const [
                          'Product',
                          'Category',
                          'Bundle',
                          'Cost',
                          'Retail',
                          'Stock',
                          'Expiry',
                          'Adjust',
                        ],
                        numericColumns: const {3, 4, 5},
                        onRowTap: (i) => _showProductModal(existing: products[i]),
                        rows: [
                          for (final p in products)
                            [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(p.category),
                              Text('${p.bundleUnit} (${p.bundleSize} pcs)'),
                              Text(formatPeso(p.costPrice)),
                              Text(
                                formatPeso(p.sellingPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                '${p.stockQuantity}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: p.isLowStock
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                              p.expirationDate == null
                                  ? const Text('—')
                                  : Text(
                                      p.isExpired
                                          ? 'EXPIRED'
                                          : formatDateShort(p.expirationDate!),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: (p.isExpired || p.isExpiringSoon)
                                            ? AppColors.warning
                                            : null,
                                      ),
                                    ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: '-1',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () => InventoryService.instance
                                        .adjustStock(product: p, delta: -1),
                                  ),
                                  IconButton(
                                    tooltip: '+1',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => InventoryService.instance
                                        .adjustStock(product: p, delta: 1),
                                  ),
                                  if (p.bundleSize > 1)
                                    IconButton(
                                      tooltip:
                                          '+1 ${p.bundleUnit} (${p.bundleSize})',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.inventory_2_outlined,
                                      ),
                                      onPressed: () =>
                                          InventoryService.instance.adjustStock(
                                            product: p,
                                            delta: p.bundleSize,
                                            reason: 'bundle_restock',
                                          ),
                                    ),
                                ],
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
        onPressed: () => _showProductModal(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Product'),
      ),
    );
  }
}
