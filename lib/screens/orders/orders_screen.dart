import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<Order> _orders  = [];
  bool        _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;
    setState(() => _loading = true);

    final data = await supabase
        .from('orders')
        .select('''
          *,
          order_items(
            id, quantity, unit_price,
            product_variants(size, color, products(name, image_url))
          )
        ''')
        .eq('user_id', auth.user!.id)
        .order('created_at', ascending: false);

    if (mounted) {
      setState(() {
        _orders  = data.map<Order>((j) => Order.fromJson(j)).toList();
        _loading = false;
      });
    }
  }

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

  IconData _statusIcon(String status) {
    switch (status) {
      case 'pending':   return Icons.hourglass_top_rounded;
      case 'confirmed': return Icons.check_circle_outline_rounded;
      case 'shipped':   return Icons.local_shipping_outlined;
      case 'delivered': return Icons.verified_rounded;
      case 'cancelled': return Icons.cancel_outlined;
      default:          return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        automaticallyImplyLeading: false,
        title: const Text('My Orders'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.gold))
          : _orders.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  color: AppTheme.gold,
                  backgroundColor: AppTheme.bgCard,
                  onRefresh: _fetchOrders,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: _orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _OrderCard(
                      order: _orders[i],
                      statusColor: _statusColor(_orders[i].status),
                      statusIcon: _statusIcon(_orders[i].status),
                      onTap: () => context.push('/order/${_orders[i].id}'),
                    ),
                  ),
                ),
    );
  }

  Widget _buildEmpty() {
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
            child: const Icon(Icons.receipt_long_outlined,
                color: AppTheme.textMuted, size: 36),
          ),
          const SizedBox(height: 24),
          const Text('No orders yet',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Place your first order to see it here',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
          const SizedBox(height: 32),
          SizedBox(
            width: 180,
            child: ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('START SHOPPING'),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final Color statusColor;
  final IconData statusIcon;
  final VoidCallback onTap;

  const _OrderCard({
    required this.order,
    required this.statusColor,
    required this.statusIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: order.status == 'pending'
                ? AppTheme.gold.withOpacity(0.4)
                : AppTheme.border,
          ),
        ),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '#${order.id.substring(0, 8).toUpperCase()}',
                            style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 8),
                          if (order.status == 'pending')
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppTheme.gold.withOpacity(0.4)),
                              ),
                              child: const Text('NEW',
                                  style: TextStyle(
                                      color: AppTheme.gold,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1)),
                            ),
                        ],
                      ),
                      Text(
                        '${order.createdAt.day}/${order.createdAt.month}/${order.createdAt.year}  ·  ${order.items.length} item${order.items.length != 1 ? 's' : ''}',
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Rs ${order.total.toStringAsFixed(0)}',
                      style: const TextStyle(
                          color: AppTheme.gold,
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: statusColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        order.status[0].toUpperCase() +
                            order.status.substring(1),
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Items preview
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(color: AppTheme.border, height: 1),
              const SizedBox(height: 12),
              ...order.items.take(2).map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.circle,
                        color: AppTheme.textMuted, size: 5),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item.productName ?? 'Product'}'
                        '${item.size != null ? ' — ${item.size}' : ''}'
                        ' × ${item.quantity}',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      'Rs ${(item.unitPrice * item.quantity).toStringAsFixed(0)}',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              )),
              if (order.items.length > 2)
                Text(
                  '+${order.items.length - 2} more item${order.items.length - 2 != 1 ? 's' : ''}',
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 12),
                ),
            ],

            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('View details',
                    style: TextStyle(
                        color: AppTheme.gold.withOpacity(0.8),
                        fontSize: 12)),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_ios,
                    color: AppTheme.gold.withOpacity(0.8), size: 10),
              ],
            ),
          ],
        ),
      ),
    );
  }
}