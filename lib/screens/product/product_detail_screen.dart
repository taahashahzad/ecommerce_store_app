import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product?         _product;
  bool             _loading       = true;
  ProductVariant?  _selectedVariant;
  int              _qty           = 1;
  bool             _addingToCart  = false;
  List<Map<String, dynamic>> _reviews = [];

  @override
  void initState() {
    super.initState();
    _fetchProduct();
    _fetchReviews();
  }

  Future<void> _fetchProduct() async {
    final data = await supabase
        .from('products')
        .select('*, categories(name), product_variants(*)')
        .eq('id', widget.productId)
        .single();
    if (mounted) {
      final product = Product.fromJson(data);
      setState(() {
        _product = product;
        _loading = false;
        if (product.variants.isNotEmpty) {
          _selectedVariant = product.variants.first;
        }
      });
    }
  }

  Future<void> _fetchReviews() async {
    final data = await supabase
        .from('reviews')
        .select('*, profiles(full_name)')
        .eq('product_id', widget.productId)
        .order('created_at', ascending: false);
    if (mounted) setState(() => _reviews = List<Map<String, dynamic>>.from(data));
  }

  Future<void> _addToCart() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to add to cart'),
            backgroundColor: Colors.red),
      );
      return;
    }

    if (_product!.variants.isNotEmpty && _selectedVariant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a variant'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _addingToCart = true);

    final variantId = _selectedVariant?.id ?? _product!.variants.first.id;
    await context.read<CartProvider>().addItem(auth.user!.id, variantId, _qty);

    if (mounted) {
      setState(() => _addingToCart = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Added to cart!'),
          backgroundColor: AppTheme.bgCard,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          action: SnackBarAction(
            label: 'View Cart',
            textColor: AppTheme.gold,
            onPressed: () => context.push('/cart'),
          ),
        ),
      );
    }
  }

  double get _price {
    if (_product == null) return 0;
    return _product!.basePrice + (_selectedVariant?.priceAdjustment ?? 0);
  }

  double get _avgRating {
    if (_reviews.isEmpty) return 0;
    return _reviews.fold<double>(0, (s, r) => s + (r['rating'] as int)) / _reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _buildSkeleton();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              _buildImageAppBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProductInfo(),
                      const SizedBox(height: 24),
                      if (_product!.variants.isNotEmpty) _buildVariants(),
                      const SizedBox(height: 24),
                      _buildQtySelector(),
                      const SizedBox(height: 32),
                      if (_product!.description != null) _buildDescription(),
                      const SizedBox(height: 32),
                      _buildReviews(),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _buildBottomBar(),
          ),
        ],
      ),
    );
  }

  Widget _buildImageAppBar() {
    return SliverAppBar(
      expandedHeight: 380,
      pinned: true,
      backgroundColor: AppTheme.bg,
      leading: GestureDetector(
        onTap: () => context.pop(),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.bg.withOpacity(0.8),
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.border),
          ),
          child: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textPrimary, size: 16),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: _product!.imageUrl != null
            ? CachedNetworkImage(
                imageUrl: _product!.imageUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(
                  color: AppTheme.bgCard,
                  child: const Icon(Icons.image_outlined,
                      color: AppTheme.textMuted, size: 48),
                ),
              )
            : Container(
                color: AppTheme.bgCard,
                child: const Center(
                  child: Icon(Icons.image_outlined,
                      color: AppTheme.textMuted, size: 64),
                ),
              ),
      ),
    );
  }

  Widget _buildProductInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_product!.categoryName != null)
          Text(
            _product!.categoryName!.toUpperCase(),
            style: const TextStyle(
                color: AppTheme.gold, fontSize: 11, letterSpacing: 2),
          ),
        const SizedBox(height: 8),
        Text(_product!.name,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 26, fontWeight: FontWeight.w600, height: 1.2)),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              'Rs ${_price.toStringAsFixed(0)}',
              style: const TextStyle(
                  color: AppTheme.gold,
                  fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            if (_reviews.isNotEmpty) ...[
              const Icon(Icons.star_rounded, color: AppTheme.gold, size: 18),
              const SizedBox(width: 4),
              Text(
                _avgRating.toStringAsFixed(1),
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                ' (${_reviews.length})',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildVariants() {
    final sizes   = _product!.variants.map((v) => v.size).whereType<String>().toSet().toList();
    final colors  = _product!.variants.map((v) => v.color).whereType<String>().toSet().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sizes.isNotEmpty) ...[
          Row(
            children: [
              const Text('Size', style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(width: 8),
              Text(
                _selectedVariant?.size ?? '',
                style: const TextStyle(color: AppTheme.gold, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            children: sizes.map((size) {
              final variant = _product!.variants
                  .firstWhere((v) => v.size == size);
              final selected = _selectedVariant?.size == size;
              final outOfStock = variant.stockQty == 0;
              return GestureDetector(
                onTap: outOfStock ? null : () => setState(() => _selectedVariant = variant),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.gold : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppTheme.gold
                          : outOfStock ? AppTheme.border.withOpacity(0.4)
                          : AppTheme.border,
                    ),
                  ),
                  child: Center(
                    child: Text(size,
                        style: TextStyle(
                          color: selected ? AppTheme.bg
                              : outOfStock ? AppTheme.textMuted
                              : AppTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          decoration: outOfStock ? TextDecoration.lineThrough : null,
                        )),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
        ],

        if (colors.isNotEmpty) ...[
          const Text('Color', style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            children: colors.map((color) {
              final selected = _selectedVariant?.color == color;
              return GestureDetector(
                onTap: () {
                  final variant = _product!.variants
                      .firstWhere((v) => v.color == color);
                  setState(() => _selectedVariant = variant);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.gold.withOpacity(0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? AppTheme.gold : AppTheme.border,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Text(color,
                      style: TextStyle(
                        color: selected ? AppTheme.gold : AppTheme.textSecondary,
                        fontSize: 13,
                      )),
                ),
              );
            }).toList(),
          ),
        ],

        if (_selectedVariant != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined,
                  color: AppTheme.textMuted, size: 14),
              const SizedBox(width: 6),
              Text(
                '${_selectedVariant!.stockQty} pieces available',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildQtySelector() {
    return Row(
      children: [
        const Text('Quantity', style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14, fontWeight: FontWeight.w500)),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppTheme.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _qtyBtn(Icons.remove, () {
                if (_qty > 1) setState(() => _qty--);
              }),
              SizedBox(
                width: 40,
                child: Text('$_qty',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              _qtyBtn(Icons.add, () => setState(() => _qty++)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.textPrimary, size: 18),
      ),
    );
  }

  Widget _buildDescription() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Description', style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Text(_product!.description!,
            style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14, height: 1.7)),
      ],
    );
  }

  Widget _buildReviews() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Reviews (${_reviews.length})',
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (_avgRating > 0)
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: AppTheme.gold, size: 16),
                  const SizedBox(width: 4),
                  Text(_avgRating.toStringAsFixed(1),
                      style: const TextStyle(
                          color: AppTheme.gold,
                          fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_reviews.isEmpty)
          const Text('No reviews yet. Be the first to review!',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13))
        else
          ..._reviews.map((r) => _ReviewCard(review: r)),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: BoxDecoration(
        color: AppTheme.bg,
        border: const Border(top: BorderSide(color: AppTheme.border, width: 0.5)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Total Price', style: TextStyle(
                  color: AppTheme.textMuted, fontSize: 12)),
              Text('Rs ${(_price * _qty).toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: AppTheme.gold,
                      fontSize: 20, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: ElevatedButton(
              onPressed: _addingToCart ? null : _addToCart,
              child: _addingToCart
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.bg))
                  : const Text('ADD TO CART'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        children: [
          Container(height: 380, color: AppTheme.bgCard),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 14, width: 80, color: AppTheme.bgSurface),
                const SizedBox(height: 12),
                Container(height: 28, color: AppTheme.bgSurface),
                const SizedBox(height: 8),
                Container(height: 28, width: 200, color: AppTheme.bgSurface),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final rating = review['rating'] as int;
    final name   = review['profiles']?['full_name'] ?? 'Customer';
    final comment = review['comment'] ?? '';
    final date = DateTime.parse(review['created_at']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.gold.withOpacity(0.3)),
                ),
                child: Center(
                  child: Text(name[0].toUpperCase(),
                      style: const TextStyle(
                          color: AppTheme.gold,
                          fontSize: 14, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13, fontWeight: FontWeight.w500)),
                    Text(
                      '${date.day}/${date.month}/${date.year}',
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(5, (i) => Icon(
                  i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: AppTheme.gold, size: 14,
                )),
              ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('"$comment"',
                style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13, height: 1.6,
                    fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }
}