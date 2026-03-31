import 'product.dart';

class CartItem {
  final String id;
  final String variantId;
  int quantity;
  final Product product;
  final ProductVariant variant;

  CartItem({
    required this.id,
    required this.variantId,
    required this.quantity,
    required this.product,
    required this.variant,
  });

  double get price => product.basePrice + variant.priceAdjustment;
  double get total => price * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final variantJson = json['product_variants'];
    final productJson = variantJson['products'];
    final variant = ProductVariant.fromJson(variantJson);
    final product = Product.fromJson({...productJson, 'product_variants': []});
    return CartItem(
      id: json['id'],
      variantId: json['variant_id'],
      quantity: json['quantity'],
      product: product,
      variant: variant,
    );
  }
}