/// A single line on an invoice or quotation.
class LineItem {
  final int? id;
  final int? productId; // null for custom (non-catalog) items
  final String description;
  final int qty;
  final double unitPrice;
  final double discountPercent;

  const LineItem({
    this.id,
    this.productId,
    required this.description,
    required this.qty,
    required this.unitPrice,
    this.discountPercent = 0,
  });

  double get subtotal => qty * unitPrice;

  double get discountAmount => subtotal * discountPercent / 100;

  double get netAmount => subtotal - discountAmount;

  double vatAmount(double vatRate) => netAmount * vatRate / 100;

  double totalInclVat(double vatRate) => netAmount + vatAmount(vatRate);

  LineItem copyWith({
    int? id,
    int? productId,
    bool clearProductId = false,
    String? description,
    int? qty,
    double? unitPrice,
    double? discountPercent,
  }) {
    return LineItem(
      id: id ?? this.id,
      productId: clearProductId ? null : (productId ?? this.productId),
      description: description ?? this.description,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      discountPercent: discountPercent ?? this.discountPercent,
    );
  }

  /// [fkColumn] is 'invoice_id' or 'quotation_id' depending on the parent.
  Map<String, Object?> toMap(String fkColumn, int fkValue) => {
        'id': id,
        fkColumn: fkValue,
        'product_id': productId,
        'description': description,
        'qty': qty,
        'unit_price': unitPrice,
        'discount_percent': discountPercent,
      };

  factory LineItem.fromMap(Map<String, Object?> map) => LineItem(
        id: map['id'] as int?,
        productId: map['product_id'] as int?,
        description: map['description'] as String? ?? '',
        qty: (map['qty'] as num?)?.toInt() ?? 1,
        unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
        discountPercent: (map['discount_percent'] as num?)?.toDouble() ?? 0,
      );
}
