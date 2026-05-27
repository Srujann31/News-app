// lib/main.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'screens.dart';

// ════════════════════════════════════════════════════════════════════════════
// COLOURS
// ════════════════════════════════════════════════════════════════════════════

const kBg       = Color(0xFF0A0A0F);
const kSurface  = Color(0xFF13131A);
const kCard     = Color(0xFF1A1A24);
const kCardHigh = Color(0xFF1E1E2A);
const kAccent   = Color(0xFF7C6FFF);
const kAccentLo = Color(0x337C6FFF);
const kLive     = Color(0xFF3B82F6);
const kText     = Color(0xFFF5F5FA);
const kTextSub  = Color(0xFF9090A8);
const kTextMute = Color(0xFF55556A);
const kBorder   = Color(0xFF252535);
const kDivider  = Color(0xFF1E1E2C);
const kRed      = Color(0xFFEF4444);
const kGreen    = Color(0xFF22C55E);

Color catColor(String c) => switch (c.toLowerCase()) {
  'technology'    => const Color(0xFF3B82F6),
  'science'       => const Color(0xFF8B5CF6),
  'business'      => const Color(0xFF10B981),
  'health'        => const Color(0xFFEC4899),
  'sports'        => const Color(0xFFF59E0B),
  'entertainment' => const Color(0xFFEF4444),
  _               => kAccent,
};

const kHeroGrad = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Colors.transparent, Color(0xF00A0A0F)],
  stops: [0.3, 1.0],
);
const kAccentGrad = LinearGradient(
  colors: [Color(0xFF7C6FFF), Color(0xFF9D94FF)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// ════════════════════════════════════════════════════════════════════════════
// TYPOGRAPHY helpers
// ════════════════════════════════════════════════════════════════════════════

TextStyle kDisplay(double size, [Color c = kText]) =>
    GoogleFonts.spaceGrotesk(fontSize: size, fontWeight: FontWeight.w800,
        color: c, height: 1.15, letterSpacing: -0.6);
TextStyle kHeadline(double size, [Color c = kText]) =>
    GoogleFonts.spaceGrotesk(fontSize: size, fontWeight: FontWeight.w700,
        color: c, height: 1.3);
TextStyle kBody(double size, [Color c = kTextSub]) =>
    GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w400,
        color: c, height: 1.6);
TextStyle kLabel(double size, [Color c = kTextSub]) =>
    GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w600,
        color: c, letterSpacing: 0.5);

// ════════════════════════════════════════════════════════════════════════════
// THEME
// ════════════════════════════════════════════════════════════════════════════

ThemeData get appTheme => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: kBg,
  colorScheme: const ColorScheme.dark(
    primary: kAccent, onPrimary: kText,
    surface: kSurface, onSurface: kText,
    error: kRed,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: kBg,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    iconTheme: IconThemeData(color: kText),
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  ),
  dividerColor: kDivider,
  splashFactory: InkRipple.splashFactory,
  highlightColor: Colors.transparent,
  splashColor: kAccentLo,
);

// ════════════════════════════════════════════════════════════════════════════
// MODEL
// ════════════════════════════════════════════════════════════════════════════

class Article {
  final String id, title, url, category;
  final String? source, author, description, imageUrl, content;
  final DateTime publishedAt;
  final int readMin;

  const Article({
    required this.id, required this.title, required this.url,
    required this.category, required this.publishedAt,
    this.source, this.author, this.description,
    this.imageUrl, this.content, this.readMin = 3,
  });

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  String get timeAgo {
    final d = DateTime.now().difference(publishedAt);
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24)  return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  factory Article.fromJson(Map<String, dynamic> j, String category) {
    final url   = j['url'] as String? ?? '';
    final pubAt = j['publishedAt'] as String? ?? '';
    final id    = url.hashCode.toString();
    final words = ((j['content'] ?? j['description'] ?? '') as String)
        .split(' ').length;
    return Article(
      id: id, title: (j['title'] as String? ?? '').trim(),
      url: url, category: category,
      source: (j['source'] as Map?)?['name'] as String?,
      author:      j['author']      as String?,
      description: j['description'] as String?,
      imageUrl:    j['urlToImage']  as String?,
      content:     j['content']     as String?,
      publishedAt: DateTime.tryParse(pubAt) ?? DateTime.now(),
      readMin:     (words / 200).ceil().clamp(1, 30),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// API SERVICE (MOCK DATA OVERRIDE)
// ════════════════════════════════════════════════════════════════════════════

class NewsApi {
  // Simulated network delay for realism
  static const _delay = Duration(milliseconds: 800);

  // ---------------- FETCH ----------------
  static Future<List<Article>> fetch({
    String category = 'For You',
    int page = 1,
  }) async {
    await Future.delayed(_delay);

    List<Article> filtered = _mockData;

    // Filter by category if it's not the default feed
    if (category != 'For You' && category != 'General') {
      filtered = _mockData
          .where((a) => a.category.toLowerCase() == category.toLowerCase())
          .toList();
    }

    // Simulate Pagination (5 items per page)
    const int itemsPerPage = 5;
    final int startIndex = (page - 1) * itemsPerPage;
    
    if (startIndex >= filtered.length) return [];
    
    final int endIndex = startIndex + itemsPerPage < filtered.length 
        ? startIndex + itemsPerPage 
        : filtered.length;

    return filtered.sublist(startIndex, endIndex);
  }

  // ---------------- SEARCH ----------------
  static Future<List<Article>> search(String query) async {
    await Future.delayed(_delay);
    final q = query.toLowerCase();
    
    return _mockData.where((a) {
      return a.title.toLowerCase().contains(q) || 
             (a.description?.toLowerCase().contains(q) ?? false) ||
             a.category.toLowerCase().contains(q);
    }).toList();
  }

  // ---------------- MOCK DATA ----------------
  static final List<Article> _mockData = [
    Article(
      id: 'mock_1',
      title: 'Mars Alpha: First Sustainable Colony Design Revealed',
      category: 'Science',
      publishedAt: DateTime.now().subtract(const Duration(minutes: 12)),
      source: 'Space Frontier',
      author: 'Dr. Sarah Jenkins',
      description: 'NASA and international partners have unveiled the comprehensive architectural plans for Mars Alpha, the first self-sustaining human habitat planned for the Martian surface.',
      imageUrl: 'https://images.unsplash.com/photo-1451187580459-43490279c0fa?auto=format&fit=crop&w=800&q=80',
      content: 'NASA and international partners have unveiled the comprehensive architectural plans for Mars Alpha, the first self-sustaining human habitat planned for the Martian surface. The design incorporates advanced closed-loop life support systems and radiation-shielding aerogel domes.\n\nExperts predict that the initial modules could be deployed as early as 2032, paving the way for a permanent human presence on the Red Planet.',
      readMin: 5,
      url: 'https://chronos.news/mars-alpha',
    ),
    Article(
      id: 'mock_2',
      title: 'GPT-5: New Neural Architecture Outperforms Humans in Logic Tests',
      category: 'Technology',
      publishedAt: DateTime.now().subtract(const Duration(minutes: 45)),
      source: 'The Tech Sentinel',
      author: 'Marcus Cole',
      description: 'The latest iteration of generative AI models has demonstrated unprecedented reasoning capabilities, solving complex logic puzzles faster than elite human groups.',
      imageUrl: 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
      content: 'The latest iteration of generative AI models has demonstrated unprecedented reasoning capabilities, solving complex logic puzzles faster than elite human groups. Utilizing a novel "dynamic synapse" architecture, the model adjusts its processing pathways in real-time.',
      readMin: 8,
      url: 'https://chronos.news/gpt-5',
    ),
    Article(
      id: 'mock_3',
      title: 'The Neural Dawn: Orchestrating Global Intelligence through Synthetic Pathways',
      category: 'Technology',
      publishedAt: DateTime.now().subtract(const Duration(hours: 2)),
      source: 'Zurich Synthesis Hub',
      author: 'Dr. Elena Vance',
      description: 'As the boundaries between biological cognition and machine learning continue to dissolve, a new era of "integrated intelligence" has emerged.',
      imageUrl: 'https://images.unsplash.com/photo-1550751827-4bd374c3f58b?auto=format&fit=crop&w=800&q=80',
      content: 'As the boundaries between biological cognition and machine learning continue to dissolve, a new era of "integrated intelligence" has emerged. Researchers at the Zurich Synthesis Hub have successfully demonstrated the first stable bridge between neuromorphic hardware and high-latency distributed networks.\n\nThe implications of this breakthrough are profound. We are no longer looking at AI as a separate entity designed to solve tasks, but as a structural overlay to existing human problem-solving frameworks.',
      readMin: 12,
      url: 'https://chronos.news/neural-dawn',
    ),
    Article(
      id: 'mock_4',
      title: 'Quantum Encryption: The End of Traditional Banking Networks?',
      category: 'Business',
      publishedAt: DateTime.now().subtract(const Duration(hours: 3)),
      source: 'Global Finance',
      author: 'Amanda Sterling',
      description: 'Major financial institutions are racing to adopt quantum-resistant ledgers as traditional cryptographic methods face obsolescence within the decade.',
      imageUrl: 'https://images.unsplash.com/photo-1611974789855-9c2a0a7236a3?auto=format&fit=crop&w=800&q=80',
      content: 'Major financial institutions are racing to adopt quantum-resistant ledgers as traditional cryptographic methods face obsolescence within the decade. The shift represents the largest infrastructure overhaul in the history of digital banking.',
      readMin: 6,
      url: 'https://chronos.news/quantum-banking',
    ),
    Article(
      id: 'mock_5',
      title: 'CRISPR 2.0: Reversing Cellular Aging in Human Trials',
      category: 'Health',
      publishedAt: DateTime.now().subtract(const Duration(hours: 5)),
      source: 'BioMed Today',
      author: 'Dr. Jonathan Reed',
      description: 'Early clinical trials show promising results in targeting and repairing degraded telomeres, potentially halting the biological aging process.',
      imageUrl: 'https://images.unsplash.com/photo-1532094349884-543bc11b234d?auto=format&fit=crop&w=800&q=80',
      content: 'Early clinical trials show promising results in targeting and repairing degraded telomeres. If sustained, these therapies could fundamentally alter the human lifespan, turning aging from an inevitability into a treatable condition.',
      readMin: 9,
      url: 'https://chronos.news/crispr-aging',
    ),
    Article(
      id: 'mock_6',
      title: 'Exo-Suit Athletics: The New Frontier of Professional Sports',
      category: 'Sports',
      publishedAt: DateTime.now().subtract(const Duration(days: 1)),
      source: 'Sports Grid',
      author: 'David Chen',
      description: 'The Augmented Athletics League (AAL) has officially launched, blending human endurance with biomechanical enhancements.',
      imageUrl: 'https://images.unsplash.com/photo-1552667466-07770ae110d0?auto=format&fit=crop&w=800&q=80',
      content: 'The Augmented Athletics League (AAL) has officially launched, blending human endurance with biomechanical enhancements. Critics argue it ruins the purity of sports, while fans praise the superhuman feats now possible on the track.',
      readMin: 4,
      url: 'https://chronos.news/exo-sports',
    ),
    Article(
      id: 'mock_7',
      title: 'Next-Gen Battery Tech Promises 1000-Mile EV Range',
      category: 'Technology',
      publishedAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      source: 'Auto Future',
      author: 'Lisa Torres',
      description: 'Solid-state sodium batteries have officially moved out of the lab and into production lines, promising to revolutionize the automotive industry.',
      imageUrl: 'https://images.unsplash.com/photo-1593941707882-a5bba14938c7?auto=format&fit=crop&w=800&q=80',
      content: 'Solid-state sodium batteries have officially moved out of the lab and into production lines. These batteries offer double the energy density of current lithium-ion cells while eliminating the risk of thermal runaway.',
      readMin: 5,
      url: 'https://chronos.news/solid-state',
    ),
    Article(
      id: 'mock_8',
      title: 'Global Markets Rally on Fusion Energy Breakthrough',
      category: 'Business',
      publishedAt: DateTime.now().subtract(const Duration(days: 2)),
      source: 'Market Watch',
      author: 'James Hasting',
      description: 'Energy stocks plummeted while tech and manufacturing surged following the announcement of the first commercially viable fusion reactor.',
      imageUrl: 'https://images.unsplash.com/photo-1590283603385-17ffb3a7f29f?auto=format&fit=crop&w=800&q=80',
      content: 'Energy stocks plummeted while tech and manufacturing surged following the announcement of the first commercially viable fusion reactor. The prospect of limitless, clean energy has caused a massive reallocation of global capital.',
      readMin: 7,
      url: 'https://chronos.news/fusion-markets',
    ),
  ];
}

// ════════════════════════════════════════════════════════════════════════════
// STATE
// ════════════════════════════════════════════════════════════════════════════

enum FeedStatus { loading, success, error, loadingMore }

class FeedState {
  final FeedStatus status;
  final List<Article> articles;
  final String? error;
  final int page;
  final bool maxReached;
  final String category;
  const FeedState({
    this.status = FeedStatus.loading,
    this.articles = const [],
    this.error,
    this.page = 1,
    this.maxReached = false,
    this.category = 'For You',
  });
  FeedState copy({FeedStatus? status, List<Article>? articles,
    String? error, int? page, bool? maxReached, String? category}) =>
      FeedState(
        status:     status     ?? this.status,
        articles:   articles   ?? this.articles,
        error:      error      ?? this.error,
        page:       page       ?? this.page,
        maxReached: maxReached ?? this.maxReached,
        category:   category   ?? this.category,
      );
}

class FeedNotifier extends StateNotifier<FeedState> {
  FeedNotifier() : super(const FeedState()) { load(); }

  Future<void> load() async {
    state = state.copy(status: FeedStatus.loading, articles: [], page: 1);
    await _fetch(1);
  }

  Future<void> refresh() async {
    state = state.copy(status: FeedStatus.loading, articles: [], page: 1);
    await _fetch(1);
  }

  Future<void> loadMore() async {
    if (state.status == FeedStatus.loadingMore || state.maxReached) return;
    state = state.copy(status: FeedStatus.loadingMore);
    await _fetch(state.page + 1);
  }

  Future<void> setCategory(String cat) async {
    if (cat == state.category) return;
    state = FeedState(category: cat, status: FeedStatus.loading);
    await _fetch(1);
  }

  Future<void> _fetch(int page) async {
    try {
      final arts = await NewsApi.fetch(category: state.category, page: page);
      final combined = page == 1
          ? arts
          : [...state.articles, ...arts.where(
              (a) => !state.articles.any((x) => x.id == a.id))];
      state = state.copy(
        status: FeedStatus.success,
        articles: combined,
        page: page,
        maxReached: arts.length < 5, // Adjusted maxReached for small mock data size
        error: null,
      );
    } catch (e) {
      state = state.copy(status: FeedStatus.error, error: e.toString());
    }
  }
}

// Saved — simple in-memory list
class SavedNotifier extends StateNotifier<List<Article>> {
  SavedNotifier() : super([]);
  void toggle(Article a) {
    if (state.any((x) => x.id == a.id)) {
      state = state.where((x) => x.id != a.id).toList();
    } else {
      state = [a, ...state];
    }
    HapticFeedback.lightImpact();
  }
  bool isSaved(String id) => state.any((x) => x.id == id);
}

// Providers
final feedProvider = StateNotifierProvider<FeedNotifier, FeedState>(
    (_) => FeedNotifier());
final savedProvider = StateNotifierProvider<SavedNotifier, List<Article>>(
    (_) => SavedNotifier());

// ════════════════════════════════════════════════════════════════════════════
// ENTRY POINT
// ════════════════════════════════════════════════════════════════════════════

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: kBg,
  ));
  runApp(const ProviderScope(child: ChronosApp()));
}

class ChronosApp extends StatelessWidget {
  const ChronosApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chronos',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const MainShell(),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// MAIN SHELL — bottom nav + IndexedStack
// ════════════════════════════════════════════════════════════════════════════

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;

  static const _screens = [HomeScreen(), SavedScreen(), ProfileScreen()];
  static const _items = [
    _NavDef(Icons.home_rounded,     Icons.home_outlined,     'Home'),
    _NavDef(Icons.bookmark_rounded, Icons.bookmark_outlined, 'Saved'),
    _NavDef(Icons.person_rounded,   Icons.person_outlined,   'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      extendBody: true,
      body: IndexedStack(index: _idx, children: _screens),
      bottomNavigationBar: _BottomNav(
        current: _idx,
        items: _items,
        onTap: (i) => setState(() => _idx = i),
      ),
    );
  }
}

class _NavDef {
  final IconData active, inactive;
  final String label;
  const _NavDef(this.active, this.inactive, this.label);
}

class _BottomNav extends StatelessWidget {
  final int current;
  final List<_NavDef> items;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.current, required this.items,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bot = MediaQuery.of(context).padding.bottom;
    return Container(
      height: 64 + bot,
      decoration: const BoxDecoration(
        color: Color(0xFF0E0E18),
        border: Border(top: BorderSide(color: kDivider, width: 0.5)),
      ),
      padding: EdgeInsets.only(bottom: bot),
      child: Row(
        children: List.generate(items.length, (i) {
          final active = current == i;
          final item   = items[i];
          return Expanded(
            child: GestureDetector(
              onTap: () { HapticFeedback.selectionClick(); onTap(i); },
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: active ? kAccentLo : Colors.transparent,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Icon(active ? item.active : item.inactive,
                        size: 22,
                        color: active ? kAccent : kTextMute),
                  ),
                  const SizedBox(height: 2),
                  Text(item.label,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? kAccent : kTextMute,
                      )),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ════════════════════════════════════════════════════════════════════════════

/// Tappable wrapper with scale animation
class Tap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Tap({super.key, required this.child, this.onTap,
      this.scale = 0.97});
  @override
  State<Tap> createState() => _TapState();
}
class _TapState extends State<Tap> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 130));
  late final Animation<double> _s = Tween(begin: 1.0, end: widget.scale)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTapDown:  (_) => _c.forward(),
    onTapUp:    (_) { _c.reverse(); widget.onTap?.call(); },
    onTapCancel: () => _c.reverse(),
    child: ScaleTransition(scale: _s, child: widget.child),
  );
}

/// Category pill
class CatBadge extends StatelessWidget {
  final String cat;
  final bool dot;
  const CatBadge(this.cat, {super.key, this.dot = true});
  @override
  Widget build(BuildContext ctx) {
    final c = catColor(cat);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: c.withOpacity(0.3), width: 0.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(width: 5, height: 5,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
        ],
        Text(cat.toUpperCase(),
            style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700,
                color: c, letterSpacing: 1.4)),
      ]),
    );
  }
}

/// Animated LIVE badge
class LiveBadge extends StatefulWidget {
  const LiveBadge({super.key});
  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}
class _LiveBadgeState extends State<LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  late final Animation<double> _a = Tween(begin: 0.4, end: 1.0)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext ctx) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
        color: kLive, borderRadius: BorderRadius.circular(100)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      AnimatedBuilder(animation: _a, builder: (_, __) =>
          Container(width: 6, height: 6, decoration: BoxDecoration(
              color: Colors.white.withOpacity(_a.value),
              shape: BoxShape.circle))),
      const SizedBox(width: 4),
      Text('LIVE', style: GoogleFonts.inter(fontSize: 9,
          fontWeight: FontWeight.w700, color: Colors.white,
          letterSpacing: 1.2)),
    ]),
  );
}

/// Bookmark button with pop animation
class BookmarkBtn extends StatefulWidget {
  final bool saved;
  final VoidCallback onTap;
  const BookmarkBtn({super.key, required this.saved, required this.onTap});
  @override
  State<BookmarkBtn> createState() => _BookmarkBtnState();
}
class _BookmarkBtnState extends State<BookmarkBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300));
  late final Animation<double> _s = Tween(begin: 1.0, end: 1.35)
      .animate(CurvedAnimation(parent: _c, curve: Curves.elasticOut));
  @override
  void didUpdateWidget(BookmarkBtn o) {
    super.didUpdateWidget(o);
    if (o.saved != widget.saved) _c.forward(from: 0);
  }
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: widget.onTap,
    child: ScaleTransition(scale: _s, child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Icon(
        widget.saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        key: ValueKey(widget.saved),
        color: widget.saved ? kAccent : kTextSub,
        size: 22,
      ),
    )),
  );
}

/// Flat card skeleton (loading placeholder)
class Skeleton extends StatefulWidget {
  final double w, h, r;
  const Skeleton({super.key, this.w = double.infinity, required this.h,
      this.r = 12});
  @override
  State<Skeleton> createState() => _SkeletonState();
}
class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  late final Animation<Color?> _col = ColorTween(begin: kCard, end: kCardHigh)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext ctx) => AnimatedBuilder(
    animation: _col,
    builder: (_, __) => Container(
      width: widget.w, height: widget.h,
      decoration: BoxDecoration(
          color: _col.value, borderRadius: BorderRadius.circular(widget.r)),
    ),
  );
}

/// Cached network image with fallback
class NetImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final String cat;
  const NetImage({super.key, this.url, this.fit = BoxFit.cover,
      this.cat = ''});
  @override
  Widget build(BuildContext ctx) {
    if (url == null || url!.isEmpty) return _fallback();
    return Image.network(url!, fit: fit,
      loadingBuilder: (_, child, prog) =>
          prog == null ? child : Container(color: kCard),
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }
  Widget _fallback() => Container(color: kCard,
      child: Icon(Icons.newspaper_rounded, size: 36,
          color: catColor(cat).withOpacity(0.25)));
}

/// Error / empty state panel
class StatePanel extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final VoidCallback? onRetry;
  const StatePanel({super.key, required this.icon, required this.title,
      required this.sub, this.onRetry});
  @override
  Widget build(BuildContext ctx) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 72, height: 72,
          decoration: BoxDecoration(color: kCard, shape: BoxShape.circle,
              border: Border.all(color: kBorder)),
          child: Icon(icon, color: kTextMute, size: 32)),
        const SizedBox(height: 16),
        Text(title, style: kHeadline(18), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(sub, style: kBody(14), textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: 24),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              decoration: BoxDecoration(
                  gradient: kAccentGrad,
                  borderRadius: BorderRadius.circular(100)),
              alignment: Alignment.center,
              child: Text('Try Again', style: kLabel(14, kText)),
            ),
          ),
        ],
      ]),
    ),
  );
} 