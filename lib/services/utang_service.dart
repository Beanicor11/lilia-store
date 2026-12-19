import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/customer.dart';
import '../models/utang_transaction.dart';

class UtangService {
  UtangService._();
  static final instance = UtangService._();

  SupabaseClient get _db => Supabase.instance.client;

  Stream<List<Customer>> watchCustomers() {
    return _db
        .from('customers')
        .stream(primaryKey: ['id'])
        .order('total_balance', ascending: false)
        .map((rows) => rows.map(Customer.fromJson).toList());
  }

  Stream<List<UtangTransaction>> watchCustomerTransactions(String customerId) {
    return _db
        .from('utang_transactions')
        .stream(primaryKey: ['id'])
        .eq('customer_id', customerId)
        .order('transaction_date', ascending: false)
        .map((rows) => rows.map(UtangTransaction.fromJson).toList());
  }

  Future<Customer> createCustomer({
    required String name,
    String phone = '',
    String notes = '',
  }) async {
    final userId = _db.auth.currentUser?.id;
    final row = await _db
        .from('customers')
        .insert({
          'name': name.trim(),
          'phone': phone.trim(),
          'notes': notes.trim(),
          'created_by': userId,
        })
        .select()
        .single();

    return Customer.fromJson(row);
  }

  Future<void> recordTransaction({
    required String customerId,
    required UtangTransactionType type,
    required double amount,
    required String itemsDescription,
    required DateTime transactionDate,
    String recordedByName = 'Store Manager',
  }) async {
    final userId = _db.auth.currentUser?.id;
    await _db.from('utang_transactions').insert({
      'customer_id': customerId,
      'type': type.dbValue,
      'amount': amount,
      'items_description': itemsDescription.trim(),
      'transaction_date': transactionDate.toUtc().toIso8601String(),
      'recorded_by': userId,
      'recorded_by_name': recordedByName,
    });
  }
}
