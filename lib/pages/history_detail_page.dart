import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/daily_entry.dart';
import '../widgets/glass_quote_card.dart';
import '../widgets/save_card_dialog.dart';
import '../widgets/soft_action_button.dart';

/// 历史里的某一期，沉浸式回看。
class HistoryDetailPage extends StatelessWidget {
  const HistoryDetailPage({super.key, required this.entry});

  final DailyEntry entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: entry.imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(color: entry.tint),
            errorWidget: (_, _, _) => Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [entry.tint.withValues(alpha: 0.85), Palette.night],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Column(
              children: [
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.5),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  height: 420,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.8),
                        Colors.black.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${entry.dateText}  ·  ${entry.weekdayText}',
                        style: sansStyle(
                          size: 10,
                          color: Colors.white.withValues(alpha: 0.78),
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  GlassQuoteCard(entry: entry),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: SoftActionButton(
                      label: '保存图文',
                      primary: true,
                      icon: Icons.download_rounded,
                      onTap: () => showSaveCardDialog(context, entry),
                    ),
                  ),
                  const SizedBox(height: 11),
                  AttributionLine(entry: entry),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
