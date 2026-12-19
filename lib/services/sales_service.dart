import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_sale.dart';

class SalesService {
  SalesService._();
  static final instance = SalesService._();

  SupabaseClient get _db => Supabase.instance.client;

  Stream<List<DailySale>> watchSales() {
    return _db
        .from('daily_sales')
        .stream(primaryKey: ['id'])
        .order('sale_date', ascending: false)
        .map((rows) => rows.map(DailySale.fromJson).toList());
  }

  Future<void> logDailySale({
    required DateTime saleDate,
    required String category,
    required double amount,
    String notes = '',
    String recordedByName = 'Store Manager',
  }) async {
    final dateStr =
        '${saleDate.year.toString().padLeft(4, '0')}-${saleDate.month.toString().padLeft(2, '0')}-${saleDate.day.toString().padLeft(2, '0')}';

    await _db.from('daily_sales').insert({
      'sale_date': dateStr,
      'category': category,
      'amount': amount,
      'notes': notes.trim(),
      'recorded_by': _db.auth.currentUser?.id,
      'recorded_by_name': recordedByName,
    });
  }
}
