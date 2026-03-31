class ProductVariant {
  final String id;
  final String productId;
  final String? size;
  final String? color;
  final double priceAdjustment;
  final int stockQty;

  ProductVariant({
    required this.id,
    required this.productId,
    this.size,
    this.color,
    required this.priceAdjustment,
    required this.stockQty,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
    id: json['id'],
    productId: json['product_id'],
    size: json['size'],
    color: json['color'],
    priceAdjustment: (json['price_adjustment'] ?? 0).toDouble(),
    stockQty: json['stock_qty'] ?? 0,
  );
}

class Product {
  final String id;
  final String name;
  final String? description;
  final double basePrice;
  final String? imageUrl;
  final String? categoryName;
  final bool isActive;
  final List<ProductVariant> variants;

  Product({
    required this.id,
    required this.name,
    this.description,
    required this.basePrice,
    this.imageUrl,
    this.categoryName,
    required this.isActive,
    this.variants = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'],
    name: json['name'],
    description: json['description'],
    basePrice: (json['base_price'] ?? 0).toDouble(),
    imageUrl: json['image_url'],
    categoryName: json['categories']?['name'],
    isActive: json['is_active'] ?? true,
    variants: (json['product_variants'] as List<dynamic>? ?? [])
        .map((v) => ProductVariant.fromJson(v))
        .toList(),
  );
}

class Category {
  final String id;
  final String name;
  final String slug;

  Category({required this.id, required this.name, required this.slug});

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'],
    name: json['name'],
    slug: json['slug'],
  );
}