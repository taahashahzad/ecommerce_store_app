import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';
import '../../models/order.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;
  bool   _loading = true;

  final _statusSteps = ['pending', 'confirmed', 'shipped', 'delivered'];

  final _statusInfo = {
    'pending':   {'label': 'Order Placed',  'desc': 'We received your order and will confirm shortly.'},
    'confirmed': {'label': 'Confirmed',     'desc': 'Your order is confirmed and being prepared.'},
    'shipped':   {'label': 'On the Way',    'desc': 'Your order has been dispatched.'},
    'delivered': {'label': 'Delivered',     'desc': 'Your order has been delivered. Enjoy!'},
    'cancelled': {'label': 'Cancelled',     'desc': 'This order has been cancelled.'},
  };

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':   return const Color(0xFFF59E0B);
      case 'confirmed': return const Color(0xFF3B82F6);
      case 'shipped':   return const Color(0xFF8B5CF6);
      case 'delivered': return const Color(0xFF10B981);
      case 'cancelled': return const Color(0xFFEF4444);
      default:          return AppTheme.textMuted;
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchOrder();
    _subscribeRealtime();
  }

  Future<void> _fetchOrder() async {
    final data = await supabase
        .from('orders')
        .select('''
          *,
          order_items(
            id, quantity, unit_price,
            product_variants(size, color, products(name, image_url))
          )
        ''')
        .eq('id', widget.orderId)
        .single();
    if (mounted) {
      setState(() {
        _order   = Order.fromJson(data);
        _loading = false;
      });
    }
  }

  void _subscribeRealtime() {
    supabase
        .channel('order-${widget.orderId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: widget.orderId,
          ),
          callback: (_) => _fetchOrder(),
        )
        .subscribe();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.gold)),
      );
    }

    final order      = _order!;
    final statusColor = _statusColor(order.status);
    final info        = _statusInfo[order.status]!;
    final stepIndex   = _statusSteps.indexOf(order.status);
    final cancelled   = order.status == 'cancelled';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textPrimary, size: 18),
        ),
        title: Text('#${order.id.substring(0, 8).toUpperCase()}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Status card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: statusColor.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                          border: Border.all(color: statusColor.withOpacity(0.3)),
                        ),
                        child: Icon(Icons.local_shipping_outlined,
                            color: statusColor, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(info['label']!,
                              style: TextStyle(
                                  color: statusColor,
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(info['desc']!,
                              style: const TextStyle(
                                  color: AppTheme.textMuted, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),

                  // Progress tracker
                  if (!cancelled) ...[
                    const SizedBox(height: 28),
                    Row(
                      children: List.generate(_statusSteps.length * 2 - 1, (i) {
                        if (i.isOdd) {
                          final lineIdx = i ~/ 2;
                          final filled  = lineIdx < stepIndex;
                          return Expanded(
                            child: Container(
                              height: 2,
                              color: filled
                                  ? AppTheme.gold
                                  : AppTheme.border,
                            ),
                          );
                        }
                        final stepIdx = i ~/ 2;
                        final done    = stepIdx <= stepIndex;
                        final current = stepIdx == stepIndex;
                        return Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              width: 28, height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done
                                    ? AppTheme.gold.withOpacity(0.15)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: done ? AppTheme.gold : AppTheme.border,
                                  width: current ? 2 : 1,
                                ),
                              ),
                              child: Center(
                                child: done && !current
                                    ? const Icon(Icons.check,
                                        color: AppTheme.gold, size: 14)
                                    : current
                                        ? Container(
                                            width: 8, height: 8,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppTheme.gold,
                                            ),
                                          )
                                        : null,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _statusInfo[_statusSteps[stepIdx]]!['label']!
                                  .split(' ')[0],
                              style: TextStyle(
                                  color: done ? AppTheme.gold : AppTheme.textMuted,
                                  fontSize: 9, letterSpacing: 0.5),
                            ),
                          ],
                        );
                      }),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Items
            _sectionTitle('Items Ordered'),
            const SizedBox(height: 12),
            ...order.items.map((item) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: item.imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: item.imageUrl!,
                            width: 64, height: 72,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              width: 64, height: 72,
                              color: AppTheme.bgSurface,
                              child: const Icon(Icons.image_outlined,
                                  color: AppTheme.textMuted, size: 24),
                            ),
                          )
                        : Container(
                            width: 64, height: 72,
                            color: AppTheme.bgSurface,
                            child: const Icon(Icons.image_outlined,
                                color: AppTheme.textMuted, size: 24),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.productName ?? 'Product',
                            style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 13, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        if (item.size != null || item.color != null)
                          Text(
                            [
                              if (item.size != null) 'Size: ${item.size}',
                              if (item.color != null) item.color!,
                            ].join(' · '),
                            style: const TextStyle(
                                color: AppTheme.textMuted, fontSize: 11),
                          ),
                        const SizedBox(height: 6),
                        Text('Qty: ${item.quantity}',
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  Text(
                    'Rs ${(item.unitPrice * item.quantity).toStringAsFixed(0)}',
                    style: const TextStyle(
                        color: AppTheme.gold,
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            )),

            const SizedBox(height: 20),

            // Payment summary
            _sectionTitle('Payment Summary'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  _row('Subtotal', 'Rs ${order.subtotal.toStringAsFixed(0)}'),
                  const SizedBox(height: 10),
                  _row('Delivery', 'Rs 300'),
                  const SizedBox(height: 10),
                  _row('Payment', 'Cash on Delivery'),
                  const Divider(color: AppTheme.border, height: 20),
                  _row('Total', 'Rs ${order.total.toStringAsFixed(0)}',
                      bold: true),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Delivery address
            if (order.shippingAddress != null) ...[
              _sectionTitle('Delivery Address'),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        color: AppTheme.gold, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(order.shippingAddress!,
                          style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13, height: 1.5)),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 16, fontWeight: FontWeight.w600));

  Widget _row(String label, String value, {bool bold = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label,
          style: TextStyle(
              color: bold ? AppTheme.textPrimary : AppTheme.textSecondary,
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
      Text(value,
          style: TextStyle(
              color: bold ? AppTheme.gold : AppTheme.textPrimary,
              fontSize: bold ? 16 : 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
    ],
  );
}