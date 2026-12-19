class DailySale {
  const DailySale({
    required this.id,
    required this.saleDate,
    required this.category,
    required this.amount,
    required this.notes,
    this.recordedByName = '',
    required this.createdAt,
  });

  final String id;
  final DateTime saleDate;
  final String category;
  final double amount;
  final String notes;
  final String recordedByName;
  final DateTime createdAt;

  factory DailySale.fromJson(Map<String, dynamic> json) {
    return DailySale(
      id: json['id'] as String,
      saleDate:
          DateTime.tryParse((json['sale_date'] as String?) ?? '') ??
          DateTime.now(),
      category: (json['category'] as String?) ?? 'General Tindahan',
      amount: ((json['amount'] as num?) ?? 0).toDouble(),
      notes: (json['notes'] as String?) ?? '',
      recordedByName: (json['recorded_by_name'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
