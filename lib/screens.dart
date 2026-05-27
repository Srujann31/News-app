// lib/screens.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'main.dart';

// ════════════════════════════════════════════════════════════════════════════
// HOME SCREEN
// ════════════════════════════════════════════════════════════════════════════

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();
  static const _cats = [
    'For You','Technology','Science','Business','Health','Sports'
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final max = _scroll.position.maxScrollExtent;
      if (_scroll.offset >= max * 0.85) {
        ref.read(feedProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() { _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(feedProvider);
    return Scaffold(
      backgroundColor: kBg,
      body: RefreshIndicator(
        color: kAccent,
        backgroundColor: kCard,
        onRefresh: () => ref.read(feedProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverAppBar(
              backgroundColor: kBg,
              pinned: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: Text('CHRONOS',
                  style: GoogleFonts.spaceGrotesk(fontSize: 18,
                      fontWeight: FontWeight.w800, letterSpacing: 3, color: kText)),
              leading: IconButton(onPressed: () {},
                  icon: const Icon(Icons.menu_rounded, color: kText)),
              actions: [
                IconButton(onPressed: () => _openSearch(context),
                    icon: const Icon(Icons.search_rounded, color: kText)),
              ],
            ),

            // Date + headline
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, MMMM d').format(DateTime.now()).toUpperCase(),
                    style: kLabel(11, kAccent).copyWith(letterSpacing: 1.5)),
                  const SizedBox(height: 6),
                  Text("Today's\nHeadlines", style: kDisplay(32)),
                ],
              ),
            )),

            // Category tabs
            SliverToBoxAdapter(child: _CatBar(
              cats: _cats,
              active: feed.category,
              onTap: (c) => ref.read(feedProvider.notifier).setCategory(c),
            )),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Body
            if (feed.status == FeedStatus.loading)
              const SliverToBoxAdapter(child: _FeedSkeleton())
            else if (feed.status == FeedStatus.error && feed.articles.isEmpty)
              SliverToBoxAdapter(child: SizedBox(height: 400,
                child: StatePanel(icon: Icons.wifi_off_rounded,
                  title: 'Connection Error',
                  sub: feed.error ?? 'Check your network and try again.',
                  onRetry: () => ref.read(feedProvider.notifier).load())))
            else if (feed.articles.isEmpty)
              const SliverToBoxAdapter(child: SizedBox(height: 400,
                child: StatePanel(icon: Icons.newspaper_rounded,
                  title: 'No Articles', sub: 'Try another category.')))
            else
              _FeedList(articles: feed.articles,
                  isLoadingMore: feed.status == FeedStatus.loadingMore),

            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }

  void _openSearch(BuildContext ctx) => Navigator.push(ctx,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => FadeTransition(opacity: a,
            child: const SearchScreen()),
        transitionDuration: const Duration(milliseconds: 220),
      ));
}

// ─── Category Tab Bar ─────────────────────────────────────────────────────────

class _CatBar extends StatelessWidget {
  final List<String> cats;
  final String active;
  final ValueChanged<String> onTap;
  const _CatBar({required this.cats, required this.active, required this.onTap});

  @override
  Widget build(BuildContext ctx) => SizedBox(
    height: 42,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: cats.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final c = cats[i];
        final on = c == active;
        return GestureDetector(
          onTap: () { HapticFeedback.selectionClick(); onTap(c); },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: on ? kAccent : kCard,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: on ? kAccent : kBorder, width: 0.5),
              boxShadow: on ? [BoxShadow(color: kAccent.withOpacity(0.3),
                  blurRadius: 10, offset: const Offset(0, 2))] : null,
            ),
            child: Text(c,
                style: GoogleFonts.inter(fontSize: 13,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: on ? kText : kTextMute)),
          ),
        );
      },
    ),
  );
}

// ─── Feed list ────────────────────────────────────────────────────────────────

class _FeedList extends ConsumerWidget {
  final List<Article> articles;
  final bool isLoadingMore;
  const _FeedList({required this.articles, required this.isLoadingMore});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = articles.first;
    final rest = articles.skip(1).toList();

    return SliverList(delegate: SliverChildBuilderDelegate((ctx, i) {
      if (i == 0) return _HeroCard(a: hero);
      if (i == 1) return Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Latest Intelligence',
                style: kHeadline(18)),
            const Icon(Icons.tune_rounded, color: kTextMute, size: 20),
          ]),
      );
      final idx = i - 2;
      if (idx >= rest.length) {
        return isLoadingMore ? const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator(
              color: kAccent, strokeWidth: 2))) : null;
      }
      final a = rest[idx];
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: idx % 3 == 0 ? _BigCard(a: a) : _SmallCard(a: a),
      );
    }, childCount: 2 + rest.length + (isLoadingMore ? 1 : 0)));
  }
}

// ─── Hero card ────────────────────────────────────────────────────────────────

class _HeroCard extends ConsumerWidget {
  final Article a;
  const _HeroCard({required this.a});

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    final saved = ref.watch(savedProvider.notifier).isSaved(a.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Tap(
        onTap: () => _open(ctx),
        scale: 0.98,
        child: Container(
          height: 360,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: kCard,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.35),
                blurRadius: 20, offset: const Offset(0, 8))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            NetImage(url: a.imageUrl, cat: a.category),
            const DecoratedBox(
                decoration: BoxDecoration(gradient: kHeroGrad)),
            Positioned(left: 16, right: 16, bottom: 16,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const LiveBadge(), const SizedBox(width: 8),
                    CatBadge(a.category),
                  ]),
                  const SizedBox(height: 10),
                  Text(a.title, style: kDisplay(20),
                      maxLines: 3, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: Text(a.source ?? '',
                        style: kBody(12), maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
                    BookmarkBtn(saved: saved,
                        onTap: () => ref.read(savedProvider.notifier).toggle(a)),
                    const SizedBox(width: 10),
                    GestureDetector(onTap: () => _open(ctx),
                      child: Row(children: [
                        Text('READ MORE', style: kLabel(11, kText)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded,
                            color: kText, size: 13),
                      ])),
                  ]),
                ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _open(BuildContext ctx) => Navigator.push(ctx,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => SlideTransition(
          position: Tween(begin: const Offset(0, 0.05), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: FadeTransition(opacity: anim, child: ArticleScreen(a: a)),
        ),
        transitionDuration: const Duration(milliseconds: 360),
      ));
}

// ─── Big card (image top) ─────────────────────────────────────────────────────

class _BigCard extends ConsumerWidget {
  final Article a;
  const _BigCard({required this.a});

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Tap(onTap: () => _open(ctx),
        child: Container(
          decoration: BoxDecoration(color: kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder, width: 0.5)),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 180, width: double.infinity,
                  child: NetImage(url: a.imageUrl, cat: a.category)),
              Padding(padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      CatBadge(a.category, dot: false),
                      const Spacer(),
                      Text(a.timeAgo, style: kLabel(10, kTextMute)),
                    ]),
                    const SizedBox(height: 8),
                    Text(a.title, style: kHeadline(15),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: Text(a.source ?? '',
                          style: kBody(12), maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                      Text('${a.readMin} MIN READ',
                          style: kLabel(10, kTextMute)),
                    ]),
                  ]),
              ),
            ]),
        ),
      ),
    );
  }

  void _open(BuildContext ctx) => Navigator.push(ctx,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => SlideTransition(
          position: Tween(begin: const Offset(0, 0.05), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: FadeTransition(opacity: anim, child: ArticleScreen(a: a)),
        ),
        transitionDuration: const Duration(milliseconds: 360),
      ));
}

// ─── Small (compact) card ─────────────────────────────────────────────────────

class _SmallCard extends ConsumerWidget {
  final Article a;
  const _SmallCard({required this.a});

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Tap(onTap: () => _open(ctx),
        child: Container(
          height: 96,
          decoration: BoxDecoration(color: kCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kBorder, width: 0.5)),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            SizedBox(width: 96,
                child: NetImage(url: a.imageUrl, cat: a.category)),
            Expanded(child: Padding(padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(children: [
                    CatBadge(a.category, dot: false),
                    const Spacer(),
                    Text(a.timeAgo, style: kLabel(9, kTextMute)),
                  ]),
                  const SizedBox(height: 5),
                  Text(a.title, style: kHeadline(13),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 5),
                  Text('${a.source ?? ''} · ${a.readMin} min',
                      style: kBody(11), maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ]),
            )),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => _showSheet(ctx, ref),
                child: const Icon(Icons.more_vert_rounded,
                    color: kTextMute, size: 18),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _open(BuildContext ctx) => Navigator.push(ctx,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => SlideTransition(
          position: Tween(begin: const Offset(0, 0.05), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: FadeTransition(opacity: anim, child: ArticleScreen(a: a)),
        ),
        transitionDuration: const Duration(milliseconds: 360),
      ));

  void _showSheet(BuildContext ctx, WidgetRef ref) {
    final saved = ref.read(savedProvider.notifier).isSaved(a.id);
    showModalBottomSheet(
      context: ctx,
      backgroundColor: kCardHigh,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 36, height: 4, margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: kBorder,
                  borderRadius: BorderRadius.circular(100))),
          ListTile(
            leading: Icon(saved ? Icons.bookmark_remove_rounded
                : Icons.bookmark_add_outlined, color: kTextSub),
            title: Text(saved ? 'Remove from Saved' : 'Save Article',
                style: kBody(15, kText)),
            onTap: () { ref.read(savedProvider.notifier).toggle(a);
              Navigator.pop(ctx); }),
          ListTile(
            leading: const Icon(Icons.share_rounded, color: kTextSub),
            title: Text('Share', style: kBody(15, kText)),
            onTap: () => Navigator.pop(ctx)),
          const SizedBox(height: 8),
        ])),
    );
  }
}

// ─── Feed skeleton ────────────────────────────────────────────────────────────

class _FeedSkeleton extends StatelessWidget {
  const _FeedSkeleton();
  @override
  Widget build(BuildContext ctx) => Column(children: [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(height: 360, decoration: BoxDecoration(
          color: kCard, borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Skeleton(w: 90, h: 20), const SizedBox(height: 10),
            const Skeleton(h: 22), const SizedBox(height: 6),
            const Skeleton(w: 200, h: 22), const SizedBox(height: 14),
            Row(children: const [
              Skeleton(w: 120, h: 12), Spacer(), Skeleton(w: 80, h: 12)]),
          ])),
    ),
    ...List.generate(3, (_) => Padding(
      padding: const EdgeInsets.only(top: 8, left: 16, right: 16),
      child: Container(height: 96, decoration: BoxDecoration(
          color: kCard, borderRadius: BorderRadius.circular(14))),
    )),
  ]);
}

// ════════════════════════════════════════════════════════════════════════════
// ARTICLE DETAIL SCREEN
// ════════════════════════════════════════════════════════════════════════════

class ArticleScreen extends ConsumerStatefulWidget {
  final Article a;
  const ArticleScreen({super.key, required this.a});
  @override
  ConsumerState<ArticleScreen> createState() => _ArticleState();
}

class _ArticleState extends ConsumerState<ArticleScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fc = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));
  late final Animation<double> _fa = CurvedAnimation(
      parent: _fc, curve: Curves.easeOut);

  @override
  void initState() { super.initState(); _fc.forward(); }
  @override
  void dispose() { _fc.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext ctx) {
    final a = widget.a;
    final saved = ref.watch(savedProvider.notifier).isSaved(a.id);
    return Scaffold(
      backgroundColor: kBg,
      extendBodyBehindAppBar: true,
      body: Stack(children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Hero image
            SliverToBoxAdapter(child: _HeroImage(a: a)),
            // Content
            SliverToBoxAdapter(child: FadeTransition(opacity: _fa,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: kDisplay(24)),
                    const SizedBox(height: 16),
                    _AuthorRow(a: a),
                    const SizedBox(height: 20),
                    Divider(color: kBorder.withOpacity(0.5)),
                    const SizedBox(height: 20),
                    _DropCap(text: a.description ??
                        'This article covers developments in ${a.category}. '
                        'Tap "Read Full Article" below to continue reading '
                        'the full piece on the source website.'),
                    const SizedBox(height: 16),
                    if (a.content != null && a.content!.isNotEmpty)
                      Text(_cleanContent(a.content!), style: kBody(16, kText)
                          .copyWith(height: 1.7)),
                    const SizedBox(height: 16),
                    // Pull quote
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                          border: Border(left: BorderSide(
                              color: kAccent, width: 3))),
                      child: Text(
                        '"Stay informed. The world moves fast — intelligence moves faster."',
                        style: kBody(15, kText).copyWith(
                            fontStyle: FontStyle.italic, height: 1.6)),
                    ),
                    const SizedBox(height: 24),
                    _RelatedSection(),
                  ]),
              ),
            )),
          ],
        ),

        // Top bar overlay
        Positioned(top: 0, left: 0, right: 0,
            child: _DetailBar(saved: saved,
                onBack: () => Navigator.pop(ctx),
                onSave: () => ref.read(savedProvider.notifier).toggle(a))),

        // CTA button
        Positioned(
          bottom: MediaQuery.of(ctx).padding.bottom + 16,
          left: 40, right: 40,
          child: _CTAButton(onTap: () {}),
        ),
      ]),
    );
  }

  String _cleanContent(String raw) {
    final cut = raw.indexOf('[+');
    return cut > 0 ? raw.substring(0, cut).trim() : raw.trim();
  }
}

class _HeroImage extends StatelessWidget {
  final Article a;
  const _HeroImage({required this.a});
  @override
  Widget build(BuildContext ctx) {
    final top = MediaQuery.of(ctx).padding.top;
    return SizedBox(
      height: 300 + top,
      child: Stack(fit: StackFit.expand, children: [
        NetImage(url: a.imageUrl, cat: a.category),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.transparent, kBg], stops: [0.4, 1.0]))),
        Positioned(left: 16, bottom: 16,
            child: CatBadge(a.category)),
      ]),
    );
  }
}

class _DetailBar extends StatelessWidget {
  final bool saved;
  final VoidCallback onBack, onSave;
  const _DetailBar({required this.saved, required this.onBack,
      required this.onSave});
  @override
  Widget build(BuildContext ctx) {
    final top = MediaQuery.of(ctx).padding.top;
    return SizedBox(
      height: top + 56,
      child: Padding(
        padding: EdgeInsets.only(top: top, left: 8, right: 8),
        child: Row(children: [
          _DBtnCircle(icon: Icons.arrow_back_ios_new_rounded, onTap: onBack),
          const Spacer(),
          Text('CHRONOS', style: GoogleFonts.spaceGrotesk(
              fontSize: 16, fontWeight: FontWeight.w800,
              color: kText, letterSpacing: 3)),
          const Spacer(),
          _DBtnCircle(icon: Icons.share_rounded, onTap: () {}),
          _DBtnCircle(
              icon: saved ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              iconColor: saved ? kAccent : null,
              onTap: onSave),
        ]),
      ),
    );
  }
}

class _DBtnCircle extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  const _DBtnCircle({required this.icon, required this.onTap, this.iconColor});
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36, height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.45),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.12), width: 0.5),
      ),
      child: Icon(icon, size: 16, color: iconColor ?? kTextSub),
    ),
  );
}

class _AuthorRow extends StatelessWidget {
  final Article a;
  const _AuthorRow({required this.a});
  @override
  Widget build(BuildContext ctx) => Row(children: [
    Container(width: 32, height: 32,
      decoration: BoxDecoration(color: kCard, shape: BoxShape.circle,
          border: Border.all(color: kBorder)),
      child: const Icon(Icons.person_rounded, size: 16, color: kTextMute)),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(a.author ?? a.source ?? 'Staff Writer',
            style: kLabel(13, kText)),
        if (a.publishedAt != DateTime(2000))
          Text(DateFormat('MMM d, yyyy').format(a.publishedAt),
              style: kLabel(10, kTextMute)),
      ])),
    const Icon(Icons.schedule_rounded, size: 12, color: kTextMute),
    const SizedBox(width: 4),
    Text('${a.readMin} MIN', style: kLabel(10, kTextMute)),
  ]);
}

class _DropCap extends StatelessWidget {
  final String text;
  const _DropCap({required this.text});
  @override
  Widget build(BuildContext ctx) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Row(crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text[0], style: GoogleFonts.spaceGrotesk(
            fontSize: 58, fontWeight: FontWeight.w800,
            color: kText, height: 0.85)),
        const SizedBox(width: 4),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 6),
            child: Text(text.substring(1),
                style: kBody(16, kText).copyWith(height: 1.7)))),
      ]);
  }
}

class _RelatedSection extends StatelessWidget {
  const _RelatedSection();
  static const _titles = ['The Cyber Paradox', 'Bio-Robotic Fusion',
    'Neural Networks 2.0'];
  @override
  Widget build(BuildContext ctx) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Related Intelligence', style: kHeadline(18)),
      const SizedBox(height: 12),
      ..._titles.map((t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          height: 68,
          decoration: BoxDecoration(color: kCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorder, width: 0.5)),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            Container(width: 68, color: kCardHigh,
                child: const Icon(Icons.article_rounded, color: kTextMute)),
            const SizedBox(width: 12),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(t, style: kHeadline(13), maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('TECHNOLOGY · 4 MIN', style: kLabel(9, kTextMute)),
                ])),
          ]),
        ),
      )),
    ],
  );
}

class _CTAButton extends StatefulWidget {
  final VoidCallback onTap;
  const _CTAButton({required this.onTap});
  @override
  State<_CTAButton> createState() => _CTAState();
}
class _CTAState extends State<_CTAButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 120));
  late final Animation<double> _s = Tween(begin: 1.0, end: 0.96)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTapDown:  (_) => _c.forward(),
    onTapUp:    (_) { _c.reverse(); widget.onTap(); },
    onTapCancel: () => _c.reverse(),
    child: ScaleTransition(scale: _s,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: kAccentGrad,
          borderRadius: BorderRadius.circular(100),
          boxShadow: [BoxShadow(color: kAccent.withOpacity(0.4),
              blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Read Full Article', style: kLabel(15, kText)),
            const SizedBox(width: 8),
            const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 16),
          ]),
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// SAVED SCREEN
// ════════════════════════════════════════════════════════════════════════════

class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});
  @override
  ConsumerState<SavedScreen> createState() => _SavedState();
}

class _SavedState extends ConsumerState<SavedScreen> {
  String _filter = 'All';
  static const _filters = ['All', 'Unread', 'Technology', 'Science'];

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(savedProvider);
    final items = _filter == 'All' ? all
        : all.where((a) =>
            a.category.toLowerCase() == _filter.toLowerCase()).toList();

    return Scaffold(
      backgroundColor: kBg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverAppBar(
            backgroundColor: kBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            pinned: true,
            title: Text('CHRONOS',
                style: GoogleFonts.spaceGrotesk(fontSize: 18,
                    fontWeight: FontWeight.w800, letterSpacing: 3, color: kText)),
          ),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Saved\nIntelligence', style: kDisplay(32)),
                const SizedBox(height: 8),
                Text('Your curated archive,\nsynchronized across devices.',
                    style: kBody(14)),
                const SizedBox(height: 16),
                // Filter chips
                SizedBox(height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final f = _filters[i];
                      final on = f == _filter;
                      return GestureDetector(
                        onTap: () => setState(() => _filter = f),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: on ? kAccent.withOpacity(0.15) : kCard,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                                color: on ? kAccent.withOpacity(0.5)
                                    : kBorder, width: 0.5),
                          ),
                          child: Text(f, style: kLabel(12,
                              on ? kAccent : kTextMute)),
                        ),
                      );
                    },
                  )),
              ]),
          )),

          if (items.isEmpty)
            const SliverFillRemaining(child: StatePanel(
                icon: Icons.bookmark_border_rounded,
                title: 'Nothing Saved Yet',
                sub: 'Bookmark articles from the home feed to find them here.'))
          else
            SliverList(delegate: SliverChildBuilderDelegate((ctx, i) {
              final a = items[i];
              return Padding(
                padding: EdgeInsets.fromLTRB(16, i == 0 ? 0 : 8, 16, 0),
                child: i == 0 ? _SavedHero(a: a) : _SavedRow(a: a),
              );
            }, childCount: items.length)),

          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

class _SavedHero extends ConsumerWidget {
  final Article a;
  const _SavedHero({required this.a});
  @override
  Widget build(BuildContext ctx, WidgetRef ref) => Tap(
    onTap: () => Navigator.push(ctx, MaterialPageRoute(
        builder: (_) => ArticleScreen(a: a))),
    scale: 0.98,
    child: Container(height: 260,
      decoration: BoxDecoration(color: kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorder, width: 0.5)),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        NetImage(url: a.imageUrl, cat: a.category),
        const DecoratedBox(
            decoration: BoxDecoration(gradient: kHeroGrad)),
        Positioned(left: 14, right: 14, bottom: 14,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CatBadge(a.category),
              const SizedBox(height: 8),
              Text(a.title, style: kHeadline(18),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Text('${a.readMin} MIN READ', style: kLabel(10, kTextSub)),
            ])),
      ])),
  );
}

class _SavedRow extends ConsumerWidget {
  final Article a;
  const _SavedRow({required this.a});
  @override
  Widget build(BuildContext ctx, WidgetRef ref) => Tap(
    onTap: () => Navigator.push(ctx, MaterialPageRoute(
        builder: (_) => ArticleScreen(a: a))),
    child: Container(height: 88,
      decoration: BoxDecoration(color: kCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kBorder, width: 0.5)),
      clipBehavior: Clip.antiAlias,
      child: Row(children: [
        SizedBox(width: 88,
            child: NetImage(url: a.imageUrl, cat: a.category)),
        Expanded(child: Padding(padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CatBadge(a.category, dot: false),
              const SizedBox(height: 5),
              Text(a.title, style: kHeadline(13),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
            ]))),
        GestureDetector(
          onTap: () => ref.read(savedProvider.notifier).toggle(a),
          child: const Padding(padding: EdgeInsets.all(12),
            child: Icon(Icons.bookmark_remove_rounded,
                color: kTextMute, size: 18))),
      ])),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// PROFILE SCREEN
// ════════════════════════════════════════════════════════════════════════════

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    final savedCount = ref.watch(savedProvider).length;
    return Scaffold(
      backgroundColor: kBg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            backgroundColor: kBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            pinned: true,
            title: Text('CHRONOS',
                style: GoogleFonts.spaceGrotesk(fontSize: 18,
                    fontWeight: FontWeight.w800, letterSpacing: 3, color: kText)),
          ),
          SliverToBoxAdapter(child: Column(children: [
            const SizedBox(height: 12),
            _AvatarRing(),
            const SizedBox(height: 14),
            Text('Srujan Pawar', style: kDisplay(22)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: kAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: kAccent.withOpacity(0.35), width: 0.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.workspace_premium_rounded,
                    size: 12, color: kAccent),
                const SizedBox(width: 5),
                Text('PREMIUM MEMBER',
                    style: kLabel(9, kAccent).copyWith(letterSpacing: 1.5)),
              ]),
            ),
            const SizedBox(height: 24),
            // Stats
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                _StatCard('1,284', 'ARTICLES READ'),
                const SizedBox(width: 8),
                _StatCard('42h', 'READING TIME'),
                const SizedBox(width: 8),
                _StatCard('$savedCount', 'SAVED'),
              ]),
            ),
            const SizedBox(height: 28),
            // Settings
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ACCOUNT SETTINGS',
                      style: kLabel(11, kTextMute).copyWith(letterSpacing: 1.5)),
                  const SizedBox(height: 12),
                  _SettingTile(Icons.person_outline_rounded,
                      'Personal Information'),
                  _SettingTile(Icons.menu_book_rounded,
                      'Reading Preferences'),
                  _SettingTile(Icons.notifications_outlined,
                      'Notifications', badge: true),
                  _SettingTile(Icons.credit_card_outlined,
                      'Subscription'),
                  _SettingTile(Icons.help_outline_rounded,
                      'Help & Support'),
                  const SizedBox(height: 8),
                  // Sign out
                  Material(color: kCard,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () {},
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: kRed.withOpacity(0.2), width: 0.5),
                        ),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          const Icon(Icons.logout_rounded,
                              color: kRed, size: 18),
                          const SizedBox(width: 8),
                          Text('Sign Out', style: kBody(15, kRed)),
                        ])),
                    )),
                ]),
            ),
            const SizedBox(height: 110),
          ])),
        ],
      ),
    );
  }
}

class _AvatarRing extends StatefulWidget {
  @override
  State<_AvatarRing> createState() => _AvatarRingState();
}
class _AvatarRingState extends State<_AvatarRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 5))..repeat();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext ctx) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) => Container(
      width: 116, height: 116,
      decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: SweepGradient(
          startAngle: _c.value * 6.283,
          endAngle: _c.value * 6.283 + 6.283,
          colors: const [kAccent, kLive, kAccent],
        )),
      padding: const EdgeInsets.all(3),
      child: child,
    ),
    child: Container(
      decoration: const BoxDecoration(
          color: kBg, shape: BoxShape.circle),
      padding: const EdgeInsets.all(3),
      child: Container(
        decoration: const BoxDecoration(
            color: kCard, shape: BoxShape.circle),
        child: const Icon(Icons.person_rounded,
            size: 52, color: kTextMute),
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String val, lbl;
  const _StatCard(this.val, this.lbl);
  @override
  Widget build(BuildContext ctx) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: kCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder, width: 0.5)),
      child: Column(children: [
        Text(val, style: kDisplay(22)),
        const SizedBox(height: 4),
        Text(lbl, style: kLabel(9, kTextMute).copyWith(letterSpacing: 0.8),
            textAlign: TextAlign.center),
      ]),
    ),
  );
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool badge;
  const _SettingTile(this.icon, this.label, {this.badge = false});
  @override
  Widget build(BuildContext ctx) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(color: kCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(12),
        splashColor: kAccentLo,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorder, width: 0.5)),
          child: Row(children: [
            Container(width: 34, height: 34,
              decoration: BoxDecoration(color: kCardHigh,
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 17, color: kTextSub)),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: kBody(15, kText))),
            if (badge)
              Container(width: 8, height: 8, margin:
                const EdgeInsets.only(right: 8),
                decoration: const BoxDecoration(
                    color: kAccent, shape: BoxShape.circle)),
            const Icon(Icons.chevron_right_rounded,
                color: kTextMute, size: 20),
          ]),
        ),
      )),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// SEARCH SCREEN
// ════════════════════════════════════════════════════════════════════════════

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchState();
}
class _SearchState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  List<Article> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focus.requestFocus());
  }

  @override
  void dispose() { _ctrl.dispose(); _focus.dispose(); super.dispose(); }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() { _results = []; _error = null; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final r = await NewsApi.search(q.trim());
      if (mounted) setState(() { _results = r; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(child: Column(children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(children: [
            Expanded(child: Container(
              height: 46,
              decoration: BoxDecoration(color: kCard,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: kBorder, width: 0.5)),
              child: TextField(
                controller: _ctrl, focusNode: _focus,
                style: kBody(14, kText),
                onChanged: (q) => _search(q),
                decoration: InputDecoration(
                  hintText: 'Search headlines...',
                  hintStyle: kBody(14),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: kTextMute, size: 19),
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? GestureDetector(onTap: () {
                          _ctrl.clear();
                          setState(() { _results = []; });
                        }, child: const Icon(Icons.close_rounded,
                              color: kTextMute, size: 17))
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 13)),
              ),
            )),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: Text('Cancel', style: kLabel(14, kAccent))),
          ]),
        ),
        Expanded(child: _buildBody()),
      ])),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(
        child: CircularProgressIndicator(color: kAccent, strokeWidth: 2));
    if (_error != null) return StatePanel(icon: Icons.wifi_off_rounded,
        title: 'Search Failed', sub: _error!, onRetry: () => _search(_ctrl.text));
    if (_ctrl.text.isEmpty) return const StatePanel(
        icon: Icons.search_rounded,
        title: 'Search Intelligence',
        sub: 'Find any article, topic, or source');
    if (_results.isEmpty && _ctrl.text.isNotEmpty) return const StatePanel(
        icon: Icons.search_off_rounded,
        title: 'No Results',
        sub: 'Try different keywords.');
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final a = _results[i];
        return Tap(
          onTap: () => Navigator.push(ctx, MaterialPageRoute(
              builder: (_) => ArticleScreen(a: a))),
          child: Container(height: 88,
            decoration: BoxDecoration(color: kCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBorder, width: 0.5)),
            clipBehavior: Clip.antiAlias,
            child: Row(children: [
              SizedBox(width: 88,
                  child: NetImage(url: a.imageUrl, cat: a.category)),
              Expanded(child: Padding(padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CatBadge(a.category, dot: false),
                    const SizedBox(height: 5),
                    Text(a.title, style: kHeadline(13),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                  ]))),
            ])),
        );
      },
    );
  }
}