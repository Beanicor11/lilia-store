abstract final class StoreCategories {
  static const iceCreamContainer = 'Ice Cream Container';
  static const aiceIceCream = 'Aice Ice Cream';
  static const generalTindahan = 'General Tindahan';

  static const all = <String>[
    iceCreamContainer,
    aiceIceCream,
    generalTindahan,
  ];
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.bundleUnit,
    required this.bundleSize,
    required this.costPrice,
    required this.sellingPrice,
    required this.stockQuantity,
    required this.lowStockThreshold,
    this.expirationDate,
    this.active = true,
  });

  final String id;
  final String name;
  final String sku;
  final String category;
  final String bundleUnit;
  final int bundleSize;
  final double costPrice;
  final double sellingPrice;
  final int stockQuantity;
  final int lowStockThreshold;
  final DateTime? expirationDate;
  final bool active;

  bool get isLowStock => stockQuantity <= lowStockThreshold;

  bool get isExpired {
    if (expirationDate == null) return false;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return expirationDate!.isBefore(todayDate);
  }

  bool get isExpiringSoon {
    if (expirationDate == null) return false;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final diff = expirationDate!.difference(todayDate).inDays;
    return diff >= 0 && diff <= 14;
  }

  double get unitCost => bundleSize > 0 ? costPrice / bundleSize : costPrice;
  double get profitPerUnit => sellingPrice - unitCost;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      sku: (json['sku'] as String?) ?? '',
      category:
          (json['category'] as String?) ?? StoreCategories.generalTindahan,
      bundleUnit: (json['bundle_unit'] as String?) ?? 'piece',
      bundleSize: ((json['bundle_size'] as num?) ?? 1).toInt(),
      costPrice: ((json['cost_price'] as num?) ?? 0).toDouble(),
      sellingPrice: ((json['selling_price'] as num?) ?? 0).toDouble(),
      stockQuantity: ((json['stock_quantity'] as num?) ?? 0).toInt(),
      lowStockThreshold: ((json['low_stock_threshold'] as num?) ?? 5).toInt(),
      expirationDate: json['expiration_date'] != null
          ? DateTime.tryParse(json['expiration_date'] as String)
          : null,
      active: (json['active'] as bool?) ?? true,
    );
  }
}
