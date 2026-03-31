class OrderItem {
  final String id;
  final int quantity;
  final double unitPrice;
  final String? productName;
  final String? size;
  final String? color;
  final String? imageUrl;

  OrderItem({
    required this.id,
    required this.quantity,
    required this.unitPrice,
    this.productName,
    this.size,
    this.color,
    this.imageUrl,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final variant = json['product_variants'];
    return OrderItem(
      id: json['id'],
      quantity: json['quantity'],
      unitPrice: (json['unit_price'] ?? 0).toDouble(),
      productName: variant?['products']?['name'],
      size: variant?['size'],
      color: variant?['color'],
      imageUrl: variant?['products']?['image_url'],
    );
  }
}

class Order {
  final String id;
  final String status;
  final String paymentStatus;
  final double subtotal;
  final double total;
  final String? shippingAddress;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.status,
    required this.paymentStatus,
    required this.subtotal,
    required this.total,
    this.shippingAddress,
    required this.createdAt,
    this.items = const [],
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'],
    status: json['status'] ?? 'pending',
    paymentStatus: json['payment_status'] ?? 'unpaid',
    subtotal: (json['subtotal'] ?? 0).toDouble(),
    total: (json['total'] ?? 0).toDouble(),
    shippingAddress: json['shipping_address'],
    createdAt: DateTime.parse(json['created_at']),
    items: (json['order_items'] as List<dynamic>? ?? [])
        .map((i) => OrderItem.fromJson(i))
        .toList(),
  );
}