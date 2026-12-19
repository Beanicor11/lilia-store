enum UtangTransactionType {
  credit,
  payment;

  String get dbValue => name;

  static UtangTransactionType fromDb(String? value) {
    return value == 'payment'
        ? UtangTransactionType.payment
        : UtangTransactionType.credit;
  }
}

class UtangTransaction {
  const UtangTransaction({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    required this.itemsDescription,
    required this.transactionDate,
    this.recordedByName = '',
  });

  final String id;
  final String customerId;
  final UtangTransactionType type;
  final double amount;
  final String itemsDescription;
  final DateTime transactionDate;
  final String recordedByName;

  bool get isCredit => type == UtangTransactionType.credit;
  bool get isPayment => type == UtangTransactionType.payment;

  factory UtangTransaction.fromJson(Map<String, dynamic> json) {
    return UtangTransaction(
      id: json['id'] as String,
      customerId: json['customer_id'] as String,
      type: UtangTransactionType.fromDb(json['type'] as String?),
      amount: ((json['amount'] as num?) ?? 0).toDouble(),
      itemsDescription: (json['items_description'] as String?) ?? '',
      transactionDate:
          DateTime.tryParse((json['transaction_date'] as String?) ?? '') ??
          DateTime.now(),
      recordedByName: (json['recorded_by_name'] as String?) ?? '',
    );
  }
}
