class ProductSale {
  const ProductSale({
    required this.id,
    required this.saleDate,
    this.productId,
    required this.productName,
    required this.category,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    this.recordedByName = '',
    required this.createdAt,
  });

  final String id;
  final DateTime saleDate;
  final String? productId;
  final String productName;
  final String category;
  final int quantity;
  final double unitPrice;
  final double totalAmount;
  final String recordedByName;
  final DateTime createdAt;

  factory ProductSale.fromJson(Map<String, dynamic> json) {
    return ProductSale(
      id: json['id'] as String,
      saleDate:
          DateTime.tryParse((json['sale_date'] as String?) ?? '') ??
          DateTime.now(),
      productId: json['product_id'] as String?,
      productName: (json['product_name'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General Tindahan',
      quantity: ((json['quantity'] as num?) ?? 1).toInt(),
      unitPrice: ((json['unit_price'] as num?) ?? 0).toDouble(),
      totalAmount: ((json['total_amount'] as num?) ?? 0).toDouble(),
      recordedByName: (json['recorded_by_name'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
