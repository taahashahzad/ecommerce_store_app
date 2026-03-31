import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/supabase_client.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _loading = true;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;

  AuthProvider() {
    _init();
  }

  void _init() {
    _user = supabase.auth.currentUser;
    _loading = false;
    supabase.auth.onAuthStateChange.listen((data) {
      _user = data.session?.user;
      notifyListeners();
    });
  }

  Future<String?> login(String email, String password) async {
  try {
    final res = await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    _user = res.user;
    notifyListeners();
    return null;
  } on AuthException catch (e) {
    return e.message;
  } catch (e) {
    return e.toString();
  }
}

  Future<String?> register(String email, String password, String fullName) async {
  try {
    final res = await supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );

    if (res.user != null) {
      // Wait a moment for the trigger to fire first
      await Future.delayed(const Duration(milliseconds: 500));
      
      await supabase.from('profiles').upsert({
        'id': res.user!.id,
        'full_name': fullName,
        'role': 'customer',
      }, onConflict: 'id');
      
      _user = res.user;
      notifyListeners();
    }
    return null;
  } on AuthException catch (e) {
    return e.message;
  } catch (e) {
    return e.toString();
  }
}

  Future<void> logout() async {
    await supabase.auth.signOut();
    _user = null;
    notifyListeners();
  }
}