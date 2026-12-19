import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../models/product_sale.dart';
import '../services/inventory_service.dart';
import '../services/product_sales_service.dart';
import '../theme/app_colors.dart';
import '../widgets/store_ui.dart';

class SoldTodayScreen extends StatefulWidget {
  const SoldTodayScreen({super.key, required this.recordedByName});

  final String recordedByName;

  @override
  State<SoldTodayScreen> createState() => _SoldTodayScreenState();
}

class _SoldTodayScreenState extends State<SoldTodayScreen> {
  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _showRecordSoldDialog() async {
    final searchCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    List<Product> products = const [];
    try {
      products = await InventoryService.instance.fetchProducts();
    } catch (_) {
      products = const [];
    }
    if (!mounted) return;

    Product? selectedProduct;
    bool saving = false;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final query = searchCtrl.text.trim().toLowerCase();
          final matches = query.isEmpty
              ? const <Product>[]
              : products
                    .where((p) => p.name.toLowerCase().contains(query))
                    .toList();
          final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
          final total = selectedProduct != null
              ? selectedProduct!.sellingPrice * (qty > 0 ? qty : 0)
              : 0.0;

          return AlertDialog(
            title: const Text('Record Product Sold Today'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: searchCtrl,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Search product *',
                          hintText: 'Type product name…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    searchCtrl.clear();
                                    setModalState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                      if (matches.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 160),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(ctx).dividerColor,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: matches.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final p = matches[i];
                              final isSelected = selectedProduct?.id == p.id;
                              return ListTile(
                                dense: true,
                                selected: isSelected,
                                title: Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${formatPeso(p.sellingPrice)} • Stock: ${p.stockQuantity}',
                                ),
                                trailing: isSelected
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.primary,
                                      )
                                    : null,
                                onTap: () => setModalState(() {
                                  selectedProduct = p;
                                  searchCtrl.clear();
                                }),
                              );
                            },
                          ),
                        ),
                      ] else if (query.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'No matching product in inventory.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                      if (selectedProduct != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              ctx,
                            ).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      selectedProduct!.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${formatPeso(selectedProduct!.sellingPrice)} each • Stock: ${selectedProduct!.stockQuantity}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setModalState(
                                  () => selectedProduct = null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Quantity Sold *',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () {
                                  final cur =
                                      int.tryParse(qtyCtrl.text.trim()) ?? 1;
                                  if (cur > 1) {
                                    setModalState(
                                      () => qtyCtrl.text = '${cur - 1}',
                                    );
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: AppColors.primary,
                                ),
                                onPressed: () {
                                  final cur =
                                      int.tryParse(qtyCtrl.text.trim()) ?? 0;
                                  setModalState(
                                    () => qtyCtrl.text = '${cur + 1}',
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          if (n == null || n <= 0) {
                            return 'Enter a valid quantity > 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            formatPeso(total),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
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
                onPressed: saving || selectedProduct == null
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setModalState(() => saving = true);
                        try {
                          await ProductSalesService.instance.recordProductSale(
                            product: selectedProduct!,
                            quantity: int.parse(qtyCtrl.text.trim()),
                            saleDate: DateTime.now(),
                            recordedByName: widget.recordedByName,
                          );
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

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product sale recorded and stock deducted.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      body: StreamBuilder<List<ProductSale>>(
        stream: ProductSalesService.instance.watchProductSales(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const StoreLoadingView(label: 'Loading products sold today…');
          }
          if (snapshot.hasError) {
            return StoreEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load product sales',
              subtitle: '${snapshot.error}',
            );
          }

          final all = snapshot.data ?? [];
          final todayList = all
              .where((s) => _isSameDay(s.saleDate, now))
              .toList();

          final totalToday = todayList.fold<double>(
            0,
            (sum, s) => sum + s.totalAmount,
          );
          final totalUnits = todayList.fold<int>(
            0,
            (sum, s) => sum + s.quantity,
          );

          double sumCat(String cat) => todayList
              .where((s) => s.category == cat)
              .fold<double>(0, (sum, s) => sum + s.totalAmount);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
            children: [
              StoreSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Sale Today (${formatDateShort(now)})',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        StoreStatusPill(
                          label: '$totalUnits pcs sold',
                          foreground: AppColors.success,
                          background: AppColors.successSoft,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatPeso(totalToday),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const Divider(height: 22),
                    _CatRow(
                      label: StoreCategories.ice,
                      amount: sumCat(StoreCategories.ice),
                    ),
                    const SizedBox(height: 4),
                    _CatRow(
                      label: StoreCategories.aiceIceCream,
                      amount: sumCat(StoreCategories.aiceIceCream),
                    ),
                    const SizedBox(height: 4),
                    _CatRow(
                      label: StoreCategories.generalTindahan,
                      amount: sumCat(StoreCategories.generalTindahan),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Products Sold Today',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (todayList.isEmpty)
                const StoreEmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'No products sold today yet',
                  subtitle:
                      'Tap "Record Sold" below to log a product sold today and automatically deduct stock.',
                )
              else
                StoreSurfaceCard(
                  padding: EdgeInsets.zero,
                  child: StoreDataTable(
                    columns: const [
                      'Product',
                      'Category',
                      'Qty',
                      'Price',
                      'Total',
                      'Time',
                    ],
                    numericColumns: const {2, 3, 4},
                    rows: [
                      for (final item in todayList)
                        [
                          Text(
                            item.productName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(item.category),
                          Text('${item.quantity}'),
                          Text(formatPeso(item.unitPrice)),
                          Text(
                            formatPeso(item.totalAmount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                          Text(
                            DateFormat('h:mm a').format(item.createdAt.toLocal()),
                          ),
                        ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showRecordSoldDialog,
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: const Text('Record Sold'),
      ),
    );
  }
}

class _CatRow extends StatelessWidget {
  const _CatRow({required this.label, required this.amount});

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
