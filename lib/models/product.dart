class Product {
  final int? id;
  final String code;
  final String name;
  final String category;
  final double costPrice;
  final double sellingPrice;
  final int stockQty;
  final int reorderLevel;
  final String supplier;
  final String notes;

  const Product({
    this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.costPrice,
    required this.sellingPrice,
    required this.stockQty,
    required this.reorderLevel,
    this.supplier = '',
    this.notes = '',
  });

  double get markupPercent =>
      costPrice > 0 ? (sellingPrice - costPrice) / costPrice * 100 : 0;

  bool get isLowStock => stockQty <= reorderLevel;

  Product copyWith({
    int? id,
    String? code,
    String? name,
    String? category,
    double? costPrice,
    double? sellingPrice,
    int? stockQty,
    int? reorderLevel,
    String? supplier,
    String? notes,
  }) {
    return Product(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      category: category ?? this.category,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      stockQty: stockQty ?? this.stockQty,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      supplier: supplier ?? this.supplier,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'name': name,
        'category': category,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'stock_qty': stockQty,
        'reorder_level': reorderLevel,
        'supplier': supplier,
        'notes': notes,
      };

  factory Product.fromMap(Map<String, Object?> map) => Product(
        id: map['id'] as int?,
        code: map['code'] as String? ?? '',
        name: map['name'] as String? ?? '',
        category: map['category'] as String? ?? 'Other',
        costPrice: (map['cost_price'] as num?)?.toDouble() ?? 0,
        sellingPrice: (map['selling_price'] as num?)?.toDouble() ?? 0,
        stockQty: (map['stock_qty'] as num?)?.toInt() ?? 0,
        reorderLevel: (map['reorder_level'] as num?)?.toInt() ?? 0,
        supplier: map['supplier'] as String? ?? '',
        notes: map['notes'] as String? ?? '',
      );
}
