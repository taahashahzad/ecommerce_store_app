import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _name    = TextEditingController();
  final _phone   = TextEditingController();
  final _address = TextEditingController();
  final _city    = TextEditingController();
  final _notes   = TextEditingController();
  bool  _loading = false;
  bool  _done    = false;
  String? _orderId;

  @override
  void dispose() {
    _name.dispose(); _phone.dispose();
    _address.dispose(); _city.dispose(); _notes.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _address.text.trim().isEmpty ||
        _city.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();

    try {
      final order = await supabase.from('orders').insert({
        'user_id':          auth.user!.id,
        'subtotal':         cart.subtotal,
        'total':            cart.total,
        'payment_method':   'cod',
        'payment_status':   'unpaid',
        'status':           'pending',
        'shipping_address': '${_name.text.trim()}, ${_phone.text.trim()}, ${_address.text.trim()}, ${_city.text.trim()}',
      }).select().single();

      await supabase.from('order_items').insert(
        cart.items.map((item) => {
          'order_id':   order['id'],
          'variant_id': item.variantId,
          'quantity':   item.quantity,
          'unit_price': item.price,
        }).toList(),
      );

      await cart.clearCart(auth.user!.id);

      if (mounted) {
        setState(() {
          _loading = false;
          _done    = true;
          _orderId = order['id'];
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return _buildSuccess();

    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textPrimary, size: 18),
        ),
        title: const Text('Checkout'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Delivery details
            _sectionTitle('Delivery Details'),
            const SizedBox(height: 16),
            _field(_name,    'Full Name *'),
            _field(_phone,   'Phone Number *',
                type: TextInputType.phone),
            _field(_address, 'Street Address *'),
            _field(_city,    'City *'),
            _field(_notes,   'Order Notes (optional)',
                maxLines: 3, required: false),

            const SizedBox(height: 28),
            _sectionTitle('Payment Method'),
            const SizedBox(height: 16),

            // COD card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.gold.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.gold.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.payments_outlined,
                        color: AppTheme.gold, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cash on Delivery',
                            style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 15, fontWeight: FontWeight.w600)),
                        SizedBox(height: 2),
                        Text('Pay when your order arrives',
                            style: TextStyle(
                                color: AppTheme.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle_rounded,
                      color: AppTheme.gold, size: 22),
                ],
              ),
            ),

            const SizedBox(height: 28),
            _sectionTitle('Order Summary'),
            const SizedBox(height: 16),

            // Items
            ...cart.items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.product.name} × ${item.quantity}',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ),
                  Text(
                    'Rs ${item.total.toStringAsFixed(0)}',
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            )),

            const Divider(color: AppTheme.border, height: 28),
            _totalRow('Subtotal', 'Rs ${cart.subtotal.toStringAsFixed(0)}'),
            const SizedBox(height: 8),
            _totalRow('Delivery', 'Rs 300'),
            const Divider(color: AppTheme.border, height: 28),
            _totalRow(
              'Total',
              'Rs ${cart.total.toStringAsFixed(0)}',
              bold: true,
            ),

            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _loading ? null : _placeOrder,
              child: _loading
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.bg))
                  : const Text('PLACE ORDER'),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccess() {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Success icon
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (_, v, __) => Transform.scale(
                  scale: v,
                  child: Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.gold, width: 1.5),
                    ),
                    child: const Icon(Icons.check_rounded,
                        color: AppTheme.gold, size: 48),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text('ORDER PLACED',
                  style: TextStyle(
                      color: AppTheme.gold,
                      fontSize: 11, letterSpacing: 3)),
              const SizedBox(height: 12),
              const Text('Thank You!',
                  style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 36, fontWeight: FontWeight.w300)),
              const SizedBox(height: 16),
              Text(
                'Order #${_orderId?.substring(0, 8).toUpperCase()}',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 15),
              ),
              const SizedBox(height: 12),
              const Text(
                'Our team will call you to confirm\ndelivery details.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 14, height: 1.6),
              ),
              const Spacer(),

              // What happens next
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    _nextStep('1', 'We confirm your order via call'),
                    const SizedBox(height: 14),
                    _nextStep('2', 'Order packed and dispatched'),
                    const SizedBox(height: 14),
                    _nextStep('3', 'Delivered in 3–5 business days'),
                    const SizedBox(height: 14),
                    _nextStep('4', 'Pay cash on delivery'),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: () => context.go('/home'),
                child: const Text('CONTINUE SHOPPING'),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => context.go('/orders'),
                child: const Text('Track my order',
                    style: TextStyle(
                        color: AppTheme.gold, fontSize: 14,
                        decoration: TextDecoration.underline,
                        decorationColor: AppTheme.gold)),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nextStep(String num, String text) {
    return Row(
      children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.gold.withOpacity(0.4)),
          ),
          child: Center(
            child: Text(num,
                style: const TextStyle(
                    color: AppTheme.gold,
                    fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(width: 14),
        Text(text,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 13)),
      ],
    );
  }

  Widget _field(TextEditingController ctrl, String label,
      {TextInputType type = TextInputType.text,
      int maxLines = 1,
      bool required = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        maxLines: maxLines,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(title,
        style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 16, fontWeight: FontWeight.w600));
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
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