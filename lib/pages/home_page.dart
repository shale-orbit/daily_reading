import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/daily_entry.dart';
import '../services/quote_service.dart';
import '../services/storage_service.dart';
import '../services/unsplash_service.dart';
import '../widgets/glass_quote_card.dart';
import '../widgets/save_card_dialog.dart';
import '../widgets/soft_action_button.dart';
import 'history_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final UnsplashService _unsplash = UnsplashService();
  final QuoteService _quotes = QuoteService();
  final StorageService _storage = StorageService();

  DailyEntry? _entry;
  bool _loading = true;
  String? _error;

  /// 刷新时垫在底层的上一张照片，避免新图下载期间露出纯色。
  String? _previousImageUrl;

  /// 图片重试计数，用于强制重建图片组件。
  int _imageRetry = 0;

  /// 当前这张照片是否已渲染出来（用于提示加载状态）。
  bool _imageReady = true;

  /// 已取回待用的图片队列，避免每次刷新都打接口。
  final List<UnsplashPhoto> _queue = [];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final history = await _storage.loadHistory();
    if (history.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _entry = history.first;
        _imageReady = false;
      });
      if (_isToday(history.first.date)) {
        setState(() => _loading = false);
        // 首屏已有内容，后台先把下一批图热起来，第一次刷新不用等接口。
        _warmUpQueue();
        return;
      }
    }
    await _fetch(randomQuote: false);
  }

  Future<void> _fetch({required bool randomQuote}) async {
    final previousUrl = _entry?.imageUrl;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final quote = randomQuote
          ? await _quotes.random(excludeText: _entry?.quote)
          : await _quotes.forToday();
      final entry = await _nextEntry(quote: quote);
      if (!mounted) return;
      setState(() {
        _previousImageUrl = previousUrl;
        _imageRetry = 0;
        _imageReady = false;
        _entry = entry;
        _loading = false;
      });
      // 当前这张先占满带宽，稍后再静默预取后面的图。
      Future.delayed(const Duration(seconds: 6), () {
        if (mounted) _prefetchNext();
      });
      await _storage.saveEntry(entry);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is UnsplashException ? error.message : '网络不太顺畅，请稍后再试';
      });
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// 从队列里取下一张，取空了才请求接口。
  Future<DailyEntry> _nextEntry({required Quote quote}) async {
    if (_queue.isEmpty) {
      _queue.addAll(await _unsplash.fetchPhotos());
    }

    _queue.removeWhere((photo) => photo.id == _entry?.id);
    if (_queue.isEmpty) {
      _queue.addAll(await _unsplash.fetchPhotos());
    }

    final photo = _queue.removeAt(0);
    return photo.toEntry(quote: quote.text, quoteTag: quote.tag);
  }

  /// 后台预热：提前拉一批图并预取缩略图与原图，让第一次「换一张」几乎立刻出图。
  Future<void> _warmUpQueue() async {
    if (_queue.isNotEmpty) return;
    try {
      final photos = await _unsplash.fetchPhotos();
      if (!mounted) return;
      _queue.addAll(photos);
      _prefetchNext();
    } catch (_) {
      // 预热失败不打扰用户，点刷新时会重新请求。
    }
  }

  /// 静默预取：把后续几张的缩略图都拿下来，并预取接下来要用的原图，
  /// 这样连续点「换一张」时几乎立刻就能看到画面。
  void _prefetchNext() {
    if (_queue.isEmpty) return;
    final thumbCount = _queue.length < 6 ? _queue.length : 6;
    for (var i = 0; i < thumbCount; i++) {
      precacheImage(
        CachedNetworkImageProvider(_queue[i].thumbUrl),
        context,
        onError: (_, _) {},
      );
    }
    // 原图体积大，只预取接下来的一张，避免和当前这张抢带宽。
    precacheImage(
      CachedNetworkImageProvider(_queue.first.imageUrl),
      context,
      onError: (_, _) {},
    );
  }

  /// 图片没加载出来时，清掉缓存并重建，让用户能手动重试。
  Future<void> _retryImage(DailyEntry entry) async {
    await CachedNetworkImage.evictFromCache(entry.imageUrl);
    if (!mounted) return;
    setState(() {
      _imageRetry++;
      _imageReady = false;
    });
  }

  /// 图片真正渲染出来后，把加载提示收起（在帧后改状态，避免 build 中 setState）。
  void _markImageReady() {
    if (_imageReady) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _imageReady) return;
      setState(() => _imageReady = true);
      // 当前图已经占好带宽，这时再预取后面几张不影响体验。
      _prefetchNext();
    });
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => HistoryPage(storage: _storage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;

    return Scaffold(
      backgroundColor: Palette.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildBackground(entry),
          if (entry != null) _buildScrims(),
          LayoutBuilder(
            builder: (context, constraints) {
              return RefreshIndicator(
                onRefresh: () => _fetch(randomQuote: true),
                color: Palette.ink,
                backgroundColor: Palette.cream,
                displacement: 28,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: constraints.maxHeight,
                    child: _buildContent(entry),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(DailyEntry? entry) {
    if (entry == null) {
      return _placeholder(null);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 上一张照片垫底：新图下载期间看到的仍是照片，而不是纯色块。
        if (_previousImageUrl != null)
          CachedNetworkImage(
            imageUrl: _previousImageUrl!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            fadeInDuration: Duration.zero,
            placeholder: (_, _) => const SizedBox.shrink(),
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          ),
        // 低清缩略图先到：模糊铺满整个屏幕，点刷新后立刻有画面。
        RepaintBoundary(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: CachedNetworkImage(
              imageUrl: entry.thumbUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              fadeInDuration: const Duration(milliseconds: 220),
              fadeInCurve: Curves.easeOut,
              placeholder: (_, _) => const SizedBox.expand(),
              errorWidget: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 520),
          child: CachedNetworkImage(
            key: ValueKey('${entry.id}_$_imageRetry'),
            imageUrl: entry.imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            fadeInDuration: const Duration(milliseconds: 560),
            fadeInCurve: Curves.easeOut,
            imageBuilder: (context, imageProvider) {
              _markImageReady();
              return Image(
                image: imageProvider,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                gaplessPlayback: true,
              );
            },
            // 有旧图垫底时保持透传，露出旧照片；否则用渐变占位。
            placeholder: (_, _) => _previousImageUrl != null
                ? const SizedBox.expand()
                : _placeholder(entry.tint),
            errorWidget: (_, _, _) => _imageError(entry),
          ),
        ),
      ],
    );
  }

  Widget _placeholder(Color? tint) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint ?? const Color(0xFF2B2B31), Palette.night],
        ),
      ),
    );
  }

  Widget _imageError(DailyEntry entry) {
    _markImageReady();
    final hasBackdrop = _previousImageUrl != null;
    return Container(
      decoration: hasBackdrop
          ? BoxDecoration(color: Colors.black.withValues(alpha: 0.30))
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [entry.tint.withValues(alpha: 0.85), Palette.night],
              ),
            ),
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: () => _retryImage(entry),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.black.withValues(alpha: 0.45),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Text(
            '图片没加载出来 · 点此重试',
            style: sansStyle(
              size: 10.5,
              color: Colors.white.withValues(alpha: 0.9),
              letterSpacing: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScrims() {
    return IgnorePointer(
      child: Column(
        children: [
          Container(
            height: 300,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.78),
                  Colors.black.withValues(alpha: 0.32),
                  Colors.transparent,
                ],
                stops: const [0, 0.5, 1],
              ),
            ),
          ),
          const Spacer(),
          Container(
            height: 440,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.80),
                  Colors.black.withValues(alpha: 0.42),
                  Colors.transparent,
                ],
                stops: const [0, 0.42, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(DailyEntry? entry) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 14),
            if (entry != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.black.withValues(alpha: 0.26),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Text(
                  '${entry.dateText}  ·  ${entry.weekdayText}  ·  第 ${entry.issue} 期',
                  style: sansStyle(
                    size: 9.5,
                    color: Colors.white.withValues(alpha: 0.92),
                    letterSpacing: 1.8,
                  ),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _buildErrorBanner(),
            ],
            Expanded(
              child: entry == null
                  ? _buildEmptyState()
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        GlassQuoteCard(entry: entry),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: SoftActionButton(
                                label: '换一张',
                                primary: true,
                                icon: Icons.refresh_rounded,
                                onTap: _loading
                                    ? null
                                    : () => _fetch(randomQuote: true),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: SoftActionButton(
                                label: '保存图文',
                                icon: Icons.download_rounded,
                                onTap: () => showSaveCardDialog(context, entry),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: SoftActionButton(
                                label: '查看历史',
                                icon: Icons.history_rounded,
                                onTap: _openHistory,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        AttributionLine(entry: entry),
                        const SizedBox(height: 7),
                        Text(
                          _imageReady ? '下拉也可换一张 · 图片加载时淡入' : '正在加载高清大图…',
                          style: sansStyle(
                            size: 9,
                            color: Colors.white.withValues(alpha: 0.42),
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '每日拾光',
                style:
                    serifStyle(
                      size: 25,
                      weight: FontWeight.w600,
                      letterSpacing: 5,
                      height: 1.25,
                    ).copyWith(
                      shadows: const [
                        Shadow(
                          color: Color(0x42000000),
                          blurRadius: 14,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'DAILY LIGHT',
                style: sansStyle(
                  size: 9.5,
                  color: Colors.white.withValues(alpha: 0.85),
                  letterSpacing: 4,
                ).copyWith(
                  shadows: const [
                    Shadow(
                      color: Color(0x73000000),
                      blurRadius: 10,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: _loading ? null : () => _fetch(randomQuote: true),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.34)),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Center(
                  child: _loading && _entry != null
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.refresh_rounded,
                          size: 17,
                          color: Colors.white,
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Palette.gold.withValues(alpha: 0.14),
        border: Border.all(color: Palette.gold.withValues(alpha: 0.26)),
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.gold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _entry == null ? _error! : '$_error · 正在展示缓存内容',
              style: sansStyle(
                size: 9.5,
                color: const Color(0xFFE6C9A4),
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 34,
              color: Colors.white.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 16),
            Text('今天的风景还没送到', style: serifStyle(size: 17, letterSpacing: 2)),
            const SizedBox(height: 10),
            Text(
              '检查一下网络，或稍后再试',
              style: sansStyle(
                size: 10.5,
                color: Colors.white.withValues(alpha: 0.55),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: () => _fetch(randomQuote: false),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: Palette.cream,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  '重新加载',
                  style: sansStyle(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: Palette.ink,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: Palette.cream,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '正在拾取今日的光…',
            style: sansStyle(
              size: 10.5,
              color: Colors.white.withValues(alpha: 0.62),
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }
}
