import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';

class BlogScreen extends StatefulWidget {
  const BlogScreen({super.key});

  @override
  State<BlogScreen> createState() => _BlogScreenState();
}

class _BlogScreenState extends State<BlogScreen> {
  List<Map<String, dynamic>> _posts      = [];
  List<String>               _categories = ['All'];
  String                     _active     = 'All';
  bool                       _loading    = true;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  Future<void> _fetchPosts() async {
    setState(() => _loading = true);
    var query = supabase
        .from('blog_posts')
        .select('*')
        .eq('is_published', true)
        .order('created_at', ascending: false);

    final data = await query;
    if (mounted) {
      final posts = List<Map<String, dynamic>>.from(data);
      final cats  = ['All', ...{...posts.map((p) => p['category'] as String? ?? 'General')}];
      setState(() {
        _posts      = posts;
        _categories = cats;
        _loading    = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered =>
      _active == 'All' ? _posts : _posts.where((p) => p['category'] == _active).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildCategoryFilter()),
          _loading ? _buildShimmer() : _buildPostsList(),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      floating: true,
      snap: true,
      backgroundColor: AppTheme.bg,
      automaticallyImplyLeading: false,
      expandedHeight: 100,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('OUR JOURNAL',
                  style: TextStyle(
                      color: AppTheme.gold,
                      fontSize: 10, letterSpacing: 3,
                      fontWeight: FontWeight.w500)),
              SizedBox(height: 6),
              Text('Stories & Ideas',
                  style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 28, fontWeight: FontWeight.w600,
                      letterSpacing: -0.5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final cat    = _categories[i];
          final active = _active == cat;
          return GestureDetector(
            onTap: () => setState(() => _active = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: active ? AppTheme.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: active ? AppTheme.gold : AppTheme.border),
              ),
              child: Center(
                child: Text(cat,
                    style: TextStyle(
                        color: active ? AppTheme.bg : AppTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
              ),
            ),
          );
        },
      ),
    );
  }

  SliverToBoxAdapter _buildShimmer() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: List.generate(3, (_) => Shimmer.fromColors(
            baseColor: AppTheme.bgCard,
            highlightColor: AppTheme.bgSurface,
            child: Container(
              height: 240,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          )),
        ),
      ),
    );
  }

  SliverPadding _buildPostsList() {
    if (_filtered.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.all(40),
        sliver: SliverToBoxAdapter(
          child: Column(
            children: const [
              Icon(Icons.article_outlined, color: AppTheme.textMuted, size: 48),
              SizedBox(height: 16),
              Text('No posts yet', style: TextStyle(
                  color: AppTheme.textMuted, fontSize: 15)),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (_, i) {
            final post = _filtered[i];
            return i == 0
                ? _FeaturedPostCard(post: post)
                : _PostCard(post: post);
          },
          childCount: _filtered.length,
        ),
      ),
    );
  }
}

class _FeaturedPostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  const _FeaturedPostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/blog/${post['slug']}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: post['cover_image_url'] != null
                  ? CachedNetworkImage(
                      imageUrl: post['cover_image_url'],
                      height: 220, width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        height: 220, color: AppTheme.bgSurface,
                        child: const Center(child: Icon(
                            Icons.image_outlined, color: AppTheme.textMuted, size: 40)),
                      ),
                    )
                  : Container(
                      height: 220, color: AppTheme.bgSurface,
                      child: const Center(child: Icon(
                          Icons.article_outlined, color: AppTheme.textMuted, size: 40)),
                    ),
            ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppTheme.gold.withOpacity(0.3)),
                        ),
                        child: Text(
                          post['category'] ?? 'General',
                          style: const TextStyle(
                              color: AppTheme.gold,
                              fontSize: 10, letterSpacing: 1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.bgSurface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('FEATURED',
                            style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 9, letterSpacing: 1.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(post['title'] ?? '',
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 20, fontWeight: FontWeight.w600,
                          height: 1.3)),
                  const SizedBox(height: 8),
                  if (post['excerpt'] != null)
                    Text(post['excerpt'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13, height: 1.6)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        _formatDate(post['created_at']),
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 11),
                      ),
                      const Spacer(),
                      const Text('Read Article',
                          style: TextStyle(
                              color: AppTheme.gold,
                              fontSize: 12, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward,
                          color: AppTheme.gold, size: 14),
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

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    final d = DateTime.parse(dateStr);
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  const _PostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/blog/${post['slug']}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: post['cover_image_url'] != null
                  ? CachedNetworkImage(
                      imageUrl: post['cover_image_url'],
                      width: 90, height: 100,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 90, height: 100,
                        color: AppTheme.bgSurface,
                        child: const Icon(Icons.article_outlined,
                            color: AppTheme.textMuted, size: 24),
                      ),
                    )
                  : Container(
                      width: 90, height: 100,
                      color: AppTheme.bgSurface,
                      child: const Icon(Icons.article_outlined,
                          color: AppTheme.textMuted, size: 24),
                    ),
            ),
            const SizedBox(width: 14),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post['category'] ?? 'General',
                    style: const TextStyle(
                        color: AppTheme.gold,
                        fontSize: 10, letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 6),
                  Text(post['title'] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14, fontWeight: FontWeight.w500,
                          height: 1.3)),
                  const SizedBox(height: 8),
                  if (post['excerpt'] != null)
                    Text(post['excerpt'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12, height: 1.5)),
                  const SizedBox(height: 8),
                  Text(
                    _formatDate(post['created_at']),
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 10),
                  ),
                ],
              ),
            ),

            const Icon(Icons.arrow_forward_ios,
                color: AppTheme.textMuted, size: 12),
          ],
        ),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    final d = DateTime.parse(dateStr);
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}