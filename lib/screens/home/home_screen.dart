import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Product>    _products   = [];
  List<Category>   _categories = [];
  bool             _loading    = true;
  String           _search     = '';
  String           _activeCategory = 'all';
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    final data = await supabase.from('categories').select('*').order('name');
    if (mounted) {
      setState(() => _categories = data.map<Category>((j) => Category.fromJson(j)).toList());
    }
  }

  Future<void> _fetchProducts() async {
    setState(() => _loading = true);
    var query = supabase
        .from('products')
        .select('*, categories(name), product_variants(*)')
        .eq('is_active', true);
    if (_activeCategory != 'all') {
      query = query.eq('category_id', _activeCategory);
    }
    if (_search.isNotEmpty) {
      query = query.ilike('name', '%$_search%');
    }
    final data = await query.order('created_at', ascending: false);
    if (mounted) {
      setState(() {
        _products = data.map<Product>((j) => Product.fromJson(j)).toList();
        _loading  = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: RefreshIndicator(
        color: AppTheme.gold,
        backgroundColor: AppTheme.bgCard,
        onRefresh: () async {
          await _fetchCategories();
          await _fetchProducts();
        },
        child: CustomScrollView(
          controller: _scrollCtrl,
          slivers: [
            _buildAppBar(user?.email),
            SliverToBoxAdapter(child: _buildSearchBar()),
            SliverToBoxAdapter(child: _buildBanner()),
            SliverToBoxAdapter(child: _buildCategoryRow()),
            SliverToBoxAdapter(child: _buildSectionHeader('New Arrivals', onSeeAll: () {})),
            _loading ? _buildShimmerGrid() : _buildProductGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(String? email) {
    final name = email?.split('@')[0] ?? 'Guest';
    return SliverAppBar(
      floating: true,
      snap: true,
      backgroundColor: AppTheme.bg,
      elevation: 0,
      expandedHeight: 70,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: SafeArea(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Hello, $name',
                        style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 13)),
                    const Text('MYSHOP',
                        style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 4)),
                  ],
                ),
                GestureDetector(
                  onTap: () => context.go('/cart'),
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shopping_bag_outlined,
                        color: AppTheme.gold, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: TextField(
        controller: _searchCtrl,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        onChanged: (v) {
          setState(() => _search = v);
          _fetchProducts();
        },
        decoration: InputDecoration(
          hintText: 'Search products...',
          prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted, size: 20),
          suffixIcon: _search.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() => _search = '');
                    _fetchProducts();
                  },
                  child: const Icon(Icons.close, color: AppTheme.textMuted, size: 18))
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1408), Color(0xFF2A2010)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppTheme.gold.withOpacity(0.2)),
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            right: -20, top: -20,
            child: Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.gold.withOpacity(0.1), width: 1),
              ),
            ),
          ),
          Positioned(
            right: 20, bottom: -30,
            child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.gold.withOpacity(0.08), width: 1),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.3)),
                  ),
                  child: const Text('NEW COLLECTION 2025',
                      style: TextStyle(color: AppTheme.gold, fontSize: 10, letterSpacing: 1.5)),
                ),
                const SizedBox(height: 12),
                const Text('Crafted for\nThose Who Know',
                    style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 22, fontWeight: FontWeight.w300,
                        height: 1.3, letterSpacing: -0.3)),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () {},
                  child: Row(
                    children: [
                      const Text('Shop Now',
                          style: TextStyle(color: AppTheme.gold, fontSize: 13,
                              fontWeight: FontWeight.w500, letterSpacing: 0.5)),
                      const SizedBox(width: 6),
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.gold.withOpacity(0.5)),
                        ),
                        child: const Icon(Icons.arrow_forward,
                            color: AppTheme.gold, size: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow() {
    final all = [Category(id: 'all', name: 'All', slug: 'all'), ..._categories];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Categories', onSeeAll: null),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: all.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final cat = all[i];
              final active = _activeCategory == cat.id;
              return GestureDetector(
                onTap: () {
                  setState(() => _activeCategory = cat.id);
                  _fetchProducts();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: active ? AppTheme.gold : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? AppTheme.gold : AppTheme.border,
                    ),
                  ),
                  child: Center(
                    child: Text(cat.name,
                        style: TextStyle(
                          color: active ? AppTheme.bg : AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                          letterSpacing: 0.3,
                        )),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18, fontWeight: FontWeight.w600)),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: const Text('See all',
                  style: TextStyle(color: AppTheme.gold, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildShimmerGrid() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.72,
          ),
          itemCount: 4,
          itemBuilder: (_, __) => Shimmer.fromColors(
            baseColor: AppTheme.bgCard,
            highlightColor: AppTheme.bgSurface,
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  SliverPadding _buildProductGrid() {
    if (_products.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.all(40),
        sliver: SliverToBoxAdapter(
          child: Column(
            children: [
              const Icon(Icons.inventory_2_outlined,
                  color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 16),
              Text(
                _search.isNotEmpty
                    ? 'No products found for "$_search"'
                    : 'No products available',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (_, i) => _ProductCard(product: _products[i]),
          childCount: _products.length,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.72,
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/product/${product.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: product.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: product.imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (_, __) => Shimmer.fromColors(
                          baseColor: AppTheme.bgCard,
                          highlightColor: AppTheme.bgSurface,
                          child: Container(color: AppTheme.bgCard),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: AppTheme.bgSurface,
                          child: const Icon(Icons.image_not_supported_outlined,
                              color: AppTheme.textMuted),
                        ),
                      )
                    : Container(
                        color: AppTheme.bgSurface,
                        child: const Center(
                          child: Icon(Icons.image_outlined,
                              color: AppTheme.textMuted, size: 32),
                        ),
                      ),
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (product.categoryName != null)
                    Text(
                      product.categoryName!.toUpperCase(),
                      style: const TextStyle(
                          color: AppTheme.gold,
                          fontSize: 9, letterSpacing: 1.5,
                          fontWeight: FontWeight.w500),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13, fontWeight: FontWeight.w500,
                        height: 1.3),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rs ${product.basePrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                            color: AppTheme.gold,
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppTheme.gold.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.add,
                            color: AppTheme.gold, size: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}