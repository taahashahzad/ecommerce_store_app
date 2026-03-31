import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../core/supabase_client.dart';
import '../../core/theme.dart';

class BlogPostScreen extends StatefulWidget {
  final String slug;
  const BlogPostScreen({super.key, required this.slug});

  @override
  State<BlogPostScreen> createState() => _BlogPostScreenState();
}

class _BlogPostScreenState extends State<BlogPostScreen> {
  Map<String, dynamic>?       _post    ;
  List<Map<String, dynamic>>  _related = [];
  bool                        _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchPost();
  }

  Future<void> _fetchPost() async {
    final data = await supabase
        .from('blog_posts')
        .select('*')
        .eq('slug', widget.slug)
        .eq('is_published', true)
        .maybeSingle();

    if (data != null && mounted) {
      setState(() { _post = data; _loading = false; });
      _fetchRelated(data['category'], data['id']);
    } else if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _fetchRelated(String? category, String id) async {
    if (category == null) return;
    final data = await supabase
        .from('blog_posts')
        .select('id, title, slug, cover_image_url, category, created_at')
        .eq('is_published', true)
        .eq('category', category)
        .neq('id', id)
        .limit(3);
    if (mounted) setState(() => _related = List<Map<String, dynamic>>.from(data));
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    final d = DateTime.parse(dateStr);
    const months = ['January','February','March','April','May','June',
                    'July','August','September','October','November','December'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  List<InlineSpan> _renderContent(String content) {
    final spans = <InlineSpan>[];
    final lines = content.split('\n');
    for (final line in lines) {
      if (line.startsWith('## ')) {
        spans.add(TextSpan(
          text: '\n${line.substring(3)}\n',
          style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20, fontWeight: FontWeight.w600, height: 2),
        ));
      } else if (line.startsWith('### ')) {
        spans.add(TextSpan(
          text: '\n${line.substring(4)}\n',
          style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 17, fontWeight: FontWeight.w600, height: 2),
        ));
      } else if (line.startsWith('- ')) {
        spans.add(TextSpan(
          text: '\n  •  ${line.substring(2)}',
          style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 15, height: 1.8),
        ));
      } else if (line == '---') {
        spans.add(const WidgetSpan(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: AppTheme.border, height: 1),
          ),
        ));
      } else if (line.isEmpty) {
        spans.add(const TextSpan(text: '\n'));
      } else {
        final parts = line.split('**');
        for (int i = 0; i < parts.length; i++) {
          spans.add(TextSpan(
            text: i == 0 ? '\n${parts[i]}' : parts[i],
            style: TextStyle(
              fontSize: 15, height: 1.8,
              fontWeight: i.isOdd ? FontWeight.w600 : FontWeight.w400,
              color: i.isOdd ? AppTheme.textPrimary : AppTheme.textSecondary,
            ),
          ));
        }
      }
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.gold)),
      );
    }

    if (_post == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppBar(backgroundColor: AppTheme.bg,
            leading: GestureDetector(
              onTap: () => context.pop(),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: AppTheme.textPrimary, size: 18),
            )),
        body: const Center(
          child: Text('Post not found',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 16)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: CustomScrollView(
        slivers: [
          // Cover image app bar
          SliverAppBar(
            expandedHeight: _post!['cover_image_url'] != null ? 280 : 0,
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
            flexibleSpace: _post!['cover_image_url'] != null
                ? FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: _post!['cover_image_url'],
                          fit: BoxFit.cover,
                        ),
                        // Gradient overlay
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppTheme.bg,
                              ],
                              stops: [0.5, 1.0],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : null,
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Meta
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
                          _post!['category'] ?? 'General',
                          style: const TextStyle(
                              color: AppTheme.gold,
                              fontSize: 10, letterSpacing: 1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _formatDate(_post!['created_at']),
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Text(_post!['title'] ?? '',
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 28, fontWeight: FontWeight.w600,
                          height: 1.25, letterSpacing: -0.3)),

                  // Excerpt
                  if (_post!['excerpt'] != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.only(left: 14),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                              color: AppTheme.gold.withOpacity(0.5),
                              width: 2),
                        ),
                      ),
                      child: Text(_post!['excerpt'],
                          style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 15, height: 1.7,
                              fontStyle: FontStyle.italic)),
                    ),
                  ],

                  // Divider
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Container(
                        width: 40, height: 1,
                        color: AppTheme.gold.withOpacity(0.4)),
                  ),

                  // Content
                  if (_post!['content'] != null)
                    RichText(
                      text: TextSpan(
                        children: _renderContent(_post!['content']),
                      ),
                    ),

                  const SizedBox(height: 40),

                  // Back button
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.border),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.arrow_back,
                              color: AppTheme.textSecondary, size: 16),
                          SizedBox(width: 8),
                          Text('Back to Journal',
                              style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                  ),

                  // Related posts
                  if (_related.isNotEmpty) ...[
                    const SizedBox(height: 40),
                    const Text('CONTINUE READING',
                        style: TextStyle(
                            color: AppTheme.gold,
                            fontSize: 10, letterSpacing: 3)),
                    const SizedBox(height: 16),
                    ..._related.map((r) => GestureDetector(
                      onTap: () => context.pushReplacement('/blog/${r['slug']}'),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: r['cover_image_url'] != null
                                  ? CachedNetworkImage(
                                      imageUrl: r['cover_image_url'],
                                      width: 64, height: 72,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: 64, height: 72,
                                      color: AppTheme.bgSurface,
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r['category'] ?? '',
                                      style: const TextStyle(
                                          color: AppTheme.gold,
                                          fontSize: 10, letterSpacing: 1)),
                                  const SizedBox(height: 4),
                                  Text(r['title'] ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500)),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios,
                                color: AppTheme.textMuted, size: 12),
                          ],
                        ),
                      ),
                    )),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}