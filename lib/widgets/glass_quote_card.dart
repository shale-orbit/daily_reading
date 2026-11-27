import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../models/daily_entry.dart';

/// 毛玻璃短句卡。
class GlassQuoteCard extends StatelessWidget {
  const GlassQuoteCard({super.key, required this.entry, this.compact = false});

  final DailyEntry entry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.fromLTRB(22, 22, 22, compact ? 18 : 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: Colors.white.withValues(alpha: 0.14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 34,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '今日短句',
                    style: sansStyle(
                      size: 9.5,
                      color: Colors.white.withValues(alpha: 0.78),
                      letterSpacing: 3.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                entry.quote,
                style:
                    serifStyle(
                      size: compact ? 17 : 19,
                      height: 1.85,
                      letterSpacing: 1.2,
                    ).copyWith(
                      shadows: const [
                        Shadow(
                          color: Color(0x38000000),
                          blurRadius: 12,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    entry.quoteTag,
                    style: sansStyle(
                      size: 9.5,
                      color: Colors.white.withValues(alpha: 0.62),
                      letterSpacing: 1.6,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    entry.issueText,
                    style: sansStyle(
                      size: 9.5,
                      color: Colors.white.withValues(alpha: 0.62),
                      letterSpacing: 1.6,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 摄影师署名，点击可跳转 Unsplash 主页。
class AttributionLine extends StatelessWidget {
  const AttributionLine({super.key, required this.entry, this.onTap});

  final DailyEntry entry;
  final VoidCallback? onTap;

  Future<void> _openProfile() async {
    final uri = Uri.tryParse(entry.photographerUrl);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // 打开失败时静默处理，不影响阅读。
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? _openProfile,
      behavior: HitTestBehavior.opaque,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '摄影 · ${entry.photographer}',
              style: sansStyle(
                size: 9.5,
                color: Colors.white.withValues(alpha: 0.72),
                letterSpacing: 1,
              ),
            ),
            TextSpan(
              text: '  /  Unsplash',
              style: sansStyle(
                size: 9.5,
                color: Colors.white.withValues(alpha: 0.48),
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
