import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/daily_entry.dart';
import '../services/storage_service.dart';
import 'history_detail_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.storage});

  final StorageService storage;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<DailyEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await widget.storage.loadHistory();
    if (!mounted) return;
    setState(() => _entries = entries);
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Palette.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '清空历史',
                style: serifStyle(
                  size: 16,
                  color: Palette.ink,
                  weight: FontWeight.w600,
                  letterSpacing: 2,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '本地缓存的历史图文会全部删除，下次进入将重新获取今日内容。',
                style: sansStyle(
                  size: 10.5,
                  color: Palette.ink.withValues(alpha: 0.6),
                  letterSpacing: 0.6,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _dialogButton(
                      label: '取消',
                      solid: false,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dialogButton(
                      label: '清空',
                      solid: true,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) return;
    await widget.storage.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;

    return Scaffold(
      backgroundColor: Palette.night,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.9),
            radius: 1.15,
            colors: [Color(0xFF2C3037), Color(0xFF17191D), Color(0xFF101114)],
            stops: [0, 0.5, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: _buildHeader(entries),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Palette.gold.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '每天保留一期 · 最多 30 天 · 离线可读',
                      style: sansStyle(
                        size: 9.5,
                        color: Colors.white.withValues(alpha: 0.45),
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Expanded(child: _buildBody(entries)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(List<DailyEntry>? entries) {
    final count = entries?.length ?? 0;

    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Center(
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 13,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '历史图文',
              style: serifStyle(
                size: 21,
                weight: FontWeight.w600,
                letterSpacing: 4,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'ARCHIVE · 共 $count 期',
              style: sansStyle(
                size: 8.5,
                color: Colors.white.withValues(alpha: 0.45),
                letterSpacing: 3,
              ),
            ),
          ],
        ),
        const Spacer(),
        GestureDetector(
          onTap: count == 0 ? null : _confirmClear,
          child: Opacity(
            opacity: count == 0 ? 0.4 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Text(
                '清空',
                style: sansStyle(
                  size: 10.5,
                  color: Colors.white.withValues(alpha: 0.7),
                  letterSpacing: 1.6,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(List<DailyEntry>? entries) {
    if (entries == null) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: Palette.cream,
          ),
        ),
      );
    }

    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 30,
              color: Colors.white.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text('还没有历史图文', style: serifStyle(size: 16, letterSpacing: 2)),
            const SizedBox(height: 10),
            Text(
              '每天打开一次，这里就会留下一天的风景',
              style: sansStyle(
                size: 10.5,
                color: Colors.white.withValues(alpha: 0.5),
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _HistoryTile(entry: entries[index]),
    );
  }

  Widget _dialogButton({
    required String label,
    required bool solid,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: solid ? Palette.ink : const Color(0xFFF1EAE0),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: sansStyle(
            size: 12,
            weight: solid ? FontWeight.w600 : FontWeight.w400,
            color: solid ? Palette.cream : const Color(0xFF7C7164),
            letterSpacing: 1.6,
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final DailyEntry entry;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HistoryDetailPage(entry: entry)),
      ),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white.withValues(alpha: 0.055),
          border: Border.all(color: Colors.white.withValues(alpha: 0.085)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                width: 62,
                height: 80,
                child: CachedNetworkImage(
                  imageUrl: entry.thumbUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(color: entry.tint),
                  errorWidget: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [entry.tint, Palette.night],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        entry.shortDateText,
                        style: serifStyle(
                          size: 17,
                          weight: FontWeight.w600,
                          letterSpacing: 1,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '${entry.weekdayText} · 第 ${entry.issue} 期',
                          style: sansStyle(
                            size: 9,
                            color: Colors.white.withValues(alpha: 0.42),
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    entry.quote,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: serifStyle(
                      size: 11.5,
                      color: Colors.white.withValues(alpha: 0.6),
                      height: 1.65,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: Palette.gold.withValues(alpha: 0.26),
                      ),
                    ),
                    child: Text(
                      entry.quoteTag,
                      style: sansStyle(
                        size: 8,
                        color: Palette.gold.withValues(alpha: 0.9),
                        letterSpacing: 1.4,
                      ),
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
}
