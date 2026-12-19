import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';
import '../models/product_sale.dart';
import 'inventory_service.dart';

class ProductSalesService {
  ProductSalesService._();
  static final instance = ProductSalesService._();

  SupabaseClient get _db => Supabase.instance.client;

  Stream<List<ProductSale>> watchProductSales() {
    return _db
        .from('product_sales')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(ProductSale.fromJson).toList());
  }

  Future<void> recordProductSale({
    required Product product,
    required int quantity,
    required DateTime saleDate,
    String recordedByName = 'Store Manager',
  }) async {
    final dateStr =
        '${saleDate.year.toString().padLeft(4, '0')}-${saleDate.month.toString().padLeft(2, '0')}-${saleDate.day.toString().padLeft(2, '0')}';

    await _db.from('product_sales').insert({
      'sale_date': dateStr,
      'product_id': product.id,
      'product_name': product.name,
      'category': product.category,
      'quantity': quantity,
      'unit_price': product.sellingPrice,
      'total_amount': product.sellingPrice * quantity,
      'recorded_by': _db.auth.currentUser?.id,
      'recorded_by_name': recordedByName,
    });

    await InventoryService.instance.adjustStock(
      product: product,
      delta: -quantity,
      reason: 'product_sale',
    );
  }
}
