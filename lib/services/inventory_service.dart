import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';

class InventoryService {
  InventoryService._();
  static final instance = InventoryService._();

  SupabaseClient get _db => Supabase.instance.client;

  Stream<List<Product>> watchProducts() {
    return _db
        .from('products')
        .stream(primaryKey: ['id'])
        .order('name', ascending: true)
        .map(
          (rows) =>
              rows.map(Product.fromJson).where((p) => p.active).toList(),
        );
  }

  Future<List<Product>> fetchProducts() async {
    final rows = await _db
        .from('products')
        .select()
        .eq('active', true)
        .order('name', ascending: true);
    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  Future<void> upsertProduct({
    String? id,
    required String name,
    String sku = '',
    required String category,
    required String bundleUnit,
    required int bundleSize,
    required double costPrice,
    required double sellingPrice,
    required int stockQuantity,
    required int lowStockThreshold,
    DateTime? expirationDate,
  }) async {
    final userId = _db.auth.currentUser?.id;
    final payload = {
      'name': name.trim(),
      'sku': sku.trim(),
      'category': category,
      'bundle_unit': bundleUnit.trim().isEmpty ? 'piece' : bundleUnit.trim(),
      'bundle_size': bundleSize < 1 ? 1 : bundleSize,
      'cost_price': costPrice,
      'selling_price': sellingPrice,
      'stock_quantity': stockQuantity < 0 ? 0 : stockQuantity,
      'low_stock_threshold': lowStockThreshold < 0 ? 0 : lowStockThreshold,
      'expiration_date': expirationDate != null
          ? '${expirationDate.year.toString().padLeft(4, '0')}-${expirationDate.month.toString().padLeft(2, '0')}-${expirationDate.day.toString().padLeft(2, '0')}'
          : null,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (id == null) {
      payload['created_by'] = userId;
      await _db.from('products').insert(payload);
    } else {
      await _db.from('products').update(payload).eq('id', id);
    }
  }

  Future<void> adjustStock({
    required Product product,
    required int delta,
    String reason = 'manual_adjustment',
  }) async {
    final newQty = (product.stockQuantity + delta).clamp(0, 999999);
    final actualDelta = newQty - product.stockQuantity;
    if (actualDelta == 0 && delta != 0) return;

    await _db
        .from('products')
        .update({
          'stock_quantity': newQty,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', product.id);

    await _db.from('inventory_movements').insert({
      'product_id': product.id,
      'change_amount': actualDelta,
      'previous_quantity': product.stockQuantity,
      'new_quantity': newQty,
      'reason': reason,
      'recorded_by': _db.auth.currentUser?.id,
    });
  }
}
