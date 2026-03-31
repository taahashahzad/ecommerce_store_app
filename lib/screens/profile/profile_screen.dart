import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading  = true;
  bool _editing  = false;
  bool _saving   = false;

  final _name    = TextEditingController();
  final _phone   = TextEditingController();
  final _address = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _address.dispose();
    super.dispose();
  }

  Future<void> _fetchProfile() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;
    final data = await supabase
        .from('profiles')
        .select('*')
        .eq('id', auth.user!.id)
        .single();
    if (mounted) {
      setState(() {
        _loading = false;
        _name.text    = data['full_name'] ?? '';
        _phone.text   = data['phone']     ?? '';
        _address.text = data['address']   ?? '';
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    await supabase.from('profiles').update({
      'full_name': _name.text.trim(),
      'phone':     _phone.text.trim(),
      'address':   _address.text.trim(),
    }).eq('id', auth.user!.id);
    if (mounted) {
      setState(() { _saving = false; _editing = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated!'),
          backgroundColor: AppTheme.bgCard,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text('Are you sure you want to sign out?',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              context.read<CartProvider>().reset();
              await context.read<AuthProvider>().logout();
              if (mounted) context.go('/login');
            },
            child: const Text('Sign Out',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        automaticallyImplyLeading: false,
        title: const Text('Profile'),
        actions: [
          if (!_loading)
            TextButton(
              onPressed: _editing
                  ? (_saving ? null : _saveProfile)
                  : () => setState(() => _editing = true),
              child: Text(
                _editing ? (_saving ? 'Saving...' : 'Save') : 'Edit',
                style: const TextStyle(
                    color: AppTheme.gold, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.gold))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [

                  // Avatar
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.gold.withOpacity(0.1),
                      border: Border.all(
                          color: AppTheme.gold.withOpacity(0.4), width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        (_name.text.isNotEmpty ? _name.text[0] : '?')
                            .toUpperCase(),
                        style: const TextStyle(
                            color: AppTheme.gold,
                            fontSize: 32, fontWeight: FontWeight.w300),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _name.text.isNotEmpty ? _name.text : 'Your Name',
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    auth.user?.email ?? '',
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 32),

                  // Profile fields
                  _sectionTitle('Personal Info'),
                  const SizedBox(height: 16),

                  _profileField(
                    icon: Icons.person_outline,
                    label: 'Full Name',
                    ctrl: _name,
                    editing: _editing,
                  ),
                  _profileField(
                    icon: Icons.phone_outlined,
                    label: 'Phone Number',
                    ctrl: _phone,
                    editing: _editing,
                    type: TextInputType.phone,
                  ),
                  _profileField(
                    icon: Icons.location_on_outlined,
                    label: 'Default Address',
                    ctrl: _address,
                    editing: _editing,
                    maxLines: 2,
                  ),

                  const SizedBox(height: 32),
                  _sectionTitle('Account'),
                  const SizedBox(height: 16),

                  // Menu items
                  _menuItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'My Orders',
                    onTap: () => context.go('/orders'),
                  ),
                  _menuItem(
                    icon: Icons.help_outline_rounded,
                    label: 'Help & Support',
                    onTap: () {},
                  ),
                  _menuItem(
                    icon: Icons.info_outline_rounded,
                    label: 'About MyShop',
                    onTap: () {},
                  ),
                  const SizedBox(height: 8),
                  _menuItem(
                    icon: Icons.logout_rounded,
                    label: 'Sign Out',
                    onTap: _logout,
                    danger: true,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String title) => Align(
    alignment: Alignment.centerLeft,
    child: Text(title,
        style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12, letterSpacing: 1.5,
            fontWeight: FontWeight.w500)),
  );

  Widget _profileField({
    required IconData icon,
    required String label,
    required TextEditingController ctrl,
    required bool editing,
    TextInputType type = TextInputType.text,
    int maxLines = 1,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: editing ? AppTheme.gold.withOpacity(0.3) : AppTheme.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.gold, size: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                editing
                    ? TextField(
                        controller: ctrl,
                        keyboardType: type,
                        maxLines: maxLines,
                        style: const TextStyle(
                            color: AppTheme.textPrimary, fontSize: 14),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                      )
                    : Text(
                        ctrl.text.isNotEmpty ? ctrl.text : 'Not set',
                        style: TextStyle(
                            color: ctrl.text.isNotEmpty
                                ? AppTheme.textPrimary
                                : AppTheme.textMuted,
                            fontSize: 14),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: danger
                  ? Colors.red.withOpacity(0.2)
                  : AppTheme.border),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: danger ? Colors.redAccent : AppTheme.textSecondary,
                size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: danger
                          ? Colors.redAccent
                          : AppTheme.textPrimary,
                      fontSize: 14, fontWeight: FontWeight.w500)),
            ),
            if (!danger)
              const Icon(Icons.arrow_forward_ios,
                  color: AppTheme.textMuted, size: 14),
          ],
        ),
      ),
    );
  }
}