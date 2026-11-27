import 'package:flutter/material.dart';

/// 一天一期图文。
class DailyEntry {
  const DailyEntry({
    required this.id,
    required this.imageUrl,
    required this.thumbUrl,
    required this.cardImageUrl,
    required this.quote,
    required this.quoteTag,
    required this.photographer,
    required this.photographerUrl,
    required this.downloadLocation,
    required this.colorValue,
    required this.date,
  });

  final String id;
  final String imageUrl;
  final String thumbUrl;
  final String cardImageUrl;
  final String quote;
  final String quoteTag;
  final String photographer;
  final String photographerUrl;
  final String? downloadLocation;
  final int colorValue;
  final DateTime date;

  /// 一年中的第几天，作为期号。
  int get issue => date.difference(DateTime(date.year, 1, 1)).inDays + 1;

  String get issueText => 'NO.${issue.toString().padLeft(3, '0')}';

  String get dateText => '${date.year}.${_two(date.month)}.${_two(date.day)}';

  String get weekdayText =>
      const ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'][date.weekday - 1];

  String get shortDateText => '${_two(date.month)}.${_two(date.day)}';

  /// 图片主色，用作加载占位背景。
  Color get tint => Color(colorValue);

  static String _two(int v) => v.toString().padLeft(2, '0');

  Map<String, dynamic> toJson() => {
    'id': id,
    'imageUrl': imageUrl,
    'thumbUrl': thumbUrl,
    'cardImageUrl': cardImageUrl,
    'quote': quote,
    'quoteTag': quoteTag,
    'photographer': photographer,
    'photographerUrl': photographerUrl,
    'downloadLocation': downloadLocation,
    'colorValue': colorValue,
    'date': date.toIso8601String(),
  };

  factory DailyEntry.fromJson(Map<String, dynamic> json) => DailyEntry(
    id: json['id'] as String,
    imageUrl: json['imageUrl'] as String,
    thumbUrl: json['thumbUrl'] as String? ?? json['imageUrl'] as String,
    cardImageUrl: json['cardImageUrl'] as String? ?? json['imageUrl'] as String,
    quote: json['quote'] as String,
    quoteTag: json['quoteTag'] as String? ?? '治愈',
    photographer: json['photographer'] as String? ?? 'Unknown',
    photographerUrl:
        json['photographerUrl'] as String? ?? 'https://unsplash.com',
    downloadLocation: json['downloadLocation'] as String?,
    colorValue: json['colorValue'] as int? ?? 0xFF2C2723,
    date: DateTime.parse(json['date'] as String),
  );
}
