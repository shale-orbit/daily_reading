import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

class Quote {
  const Quote({required this.text, required this.tag});

  final String text;
  final String tag;
}

/// 本地内置的治愈短句库（assets/quotes.json，共 100 条）。
class QuoteService {
  List<Quote>? _cache;

  Future<List<Quote>> _load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/quotes.json');
    final list = (json.decode(raw) as List<dynamic>)
        .map(
          (item) => Quote(
            text: (item as Map<String, dynamic>)['text'] as String,
            tag: item['tag'] as String? ?? '治愈',
          ),
        )
        .toList();
    _cache = list;
    return list;
  }

  /// 当天固定的一句：按当年第几天取，保证同一天打开内容一致。
  Future<Quote> forToday() async {
    final list = await _load();
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return list[dayOfYear % list.length];
  }

  /// 刷新时换一句，尽量与当前不同。
  Future<Quote> random({String? excludeText}) async {
    final list = await _load();
    if (list.length < 2) return list.first;
    final random = Random();
    Quote next = list[random.nextInt(list.length)];
    var guard = 0;
    while (next.text == excludeText && guard < 8) {
      next = list[random.nextInt(list.length)];
      guard++;
    }
    return next;
  }
}
