class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.notes,
    required this.totalBalance,
    this.lastTransactionAt,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String notes;
  final double totalBalance;
  final DateTime? lastTransactionAt;
  final DateTime createdAt;

  bool get hasActiveUtang => totalBalance > 0;

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      totalBalance: ((json['total_balance'] as num?) ?? 0).toDouble(),
      lastTransactionAt: json['last_transaction_at'] != null
          ? DateTime.tryParse(json['last_transaction_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
