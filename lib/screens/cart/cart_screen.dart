import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textPrimary, size: 18),
        ),
        title: Column(
          children: [
            const Text('My Cart'),
            if (cart.count > 0)
              Text('${cart.count} item${cart.count > 1 ? 's' : ''}',
                  style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12, fontWeight: FontWeight.w400)),
          ],
        ),
      ),
      body: cart.loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.gold))
          : cart.items.isEmpty
              ? _buildEmpty(context)
              : _buildCart(context, cart, auth),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.border),
            ),
            child: const Icon(Icons.shopping_bag_outlined,
                color: AppTheme.textMuted, size: 36),
          ),
          const SizedBox(height: 24),
          const Text('Your cart is empty',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Add products to get started',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
          const SizedBox(height: 32),
          SizedBox(
            width: 180,
            child: ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('SHOP NOW'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCart(
      BuildContext context, CartProvider cart, AuthProvider auth) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: cart.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (_, i) => _CartItemCard(
              item: cart.items[i],
              onRemove: () => cart.removeItem(auth.user!.id, cart.items[i].id),
            ),
          ),
        ),
        _buildSummary(context, cart, auth),
      ],
    );
  }

  Widget _buildSummary(
      BuildContext context, CartProvider cart, AuthProvider auth) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      decoration: const BoxDecoration(
        color: AppTheme.bgCard,
        border: Border(top: BorderSide(color: AppTheme.border, width: 0.5)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: AppTheme.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          _summaryRow('Subtotal', 'Rs ${cart.subtotal.toStringAsFixed(0)}'),
          const SizedBox(height: 10),
          _summaryRow('Delivery', 'Rs 300'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: AppTheme.border, height: 1),
          ),
          _summaryRow(
            'Total',
            'Rs ${cart.total.toStringAsFixed(0)}',
            bold: true,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => context.push('/checkout'),
            child: const Text('PROCEED TO CHECKOUT'),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => context.go('/home'),
            child: const Text('Continue Shopping',
                style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                    decorationColor: AppTheme.textMuted)),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: bold ? AppTheme.textPrimary : AppTheme.textSecondary,
                fontSize: bold ? 16 : 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        Text(value,
            style: TextStyle(
                color: bold ? AppTheme.gold : AppTheme.textPrimary,
                fontSize: bold ? 18 : 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
      ],
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final dynamic item;
  final VoidCallback onRemove;
  const _CartItemCard({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: item.product.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: item.product.imageUrl!,
                    width: 80, height: 90,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(
                      width: 80, height: 90,
                      color: AppTheme.bgSurface,
                      child: const Icon(Icons.image_outlined,
                          color: AppTheme.textMuted),
                    ),
                  )
                : Container(
                    width: 80, height: 90,
                    color: AppTheme.bgSurface,
                    child: const Icon(Icons.image_outlined,
                        color: AppTheme.textMuted),
                  ),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                if (item.variant.size != null || item.variant.color != null)
                  Text(
                    [
                      if (item.variant.size != null) 'Size: ${item.variant.size}',
                      if (item.variant.color != null) item.variant.color,
                    ].join(' · '),
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 12),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rs ${item.price.toStringAsFixed(0)} × ${item.quantity}',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12),
                    ),
                    Text(
                      'Rs ${item.total.toStringAsFixed(0)}',
                      style: const TextStyle(
                          color: AppTheme.gold,
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Remove
          GestureDetector(
            onTap: onRemove,
            child: Container(
              margin: const EdgeInsets.only(left: 8),
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.2)),
              ),
              child: const Icon(Icons.delete_outline,
                  color: Colors.redAccent, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}