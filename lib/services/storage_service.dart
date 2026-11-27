import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/daily_entry.dart';

/// 本地缓存：一天一期，最多保留 30 天。
class StorageService {
  static const String _historyKey = 'daily_reading_history_v1';

  Future<List<DailyEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return list
          .map((item) => DailyEntry.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveEntry(DailyEntry entry) async {
    final list = await loadHistory();
    final today = DateTime.now();
    list.removeWhere((item) => _isSameDay(item.date, today));
    list.insert(0, entry);
    if (list.length > ApiConfig.historyLimit) {
      list.removeRange(ApiConfig.historyLimit, list.length);
    }
    await _write(list);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> _write(List<DailyEntry> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      json.encode(list.map((item) => item.toJson()).toList()),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
