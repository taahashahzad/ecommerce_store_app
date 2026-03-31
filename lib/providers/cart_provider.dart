import 'package:flutter/material.dart';
import '../core/supabase_client.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  List<CartItem> _items = [];
  bool _loading = false;

  List<CartItem> get items => _items;
  bool get loading => _loading;
  int get count => _items.fold(0, (s, i) => s + i.quantity);
  double get subtotal => _items.fold(0, (s, i) => s + i.total);
  double get total => subtotal + 300;

  Future<void> fetchCart(String userId) async {
    _loading = true;
    notifyListeners();
    final data = await supabase
        .from('cart_items')
        .select('*, product_variants(*, products(*))')
        .eq('user_id', userId);
    _items = data.map<CartItem>((j) => CartItem.fromJson(j)).toList();
    _loading = false;
    notifyListeners();
  }

  Future<void> addItem(String userId, String variantId, int qty) async {
    final existing = _items.where((i) => i.variantId == variantId).firstOrNull;
    if (existing != null) {
      await supabase.from('cart_items')
          .update({'quantity': existing.quantity + qty})
          .eq('id', existing.id);
    } else {
      await supabase.from('cart_items').insert({
        'user_id': userId,
        'variant_id': variantId,
        'quantity': qty,
      });
    }
    await fetchCart(userId);
  }

  Future<void> removeItem(String userId, String itemId) async {
    await supabase.from('cart_items').delete().eq('id', itemId);
    await fetchCart(userId);
  }

  Future<void> clearCart(String userId) async {
    await supabase.from('cart_items').delete().eq('user_id', userId);
    _items = [];
    notifyListeners();
  }

  void reset() {
    _items = [];
    notifyListeners();
  }
}