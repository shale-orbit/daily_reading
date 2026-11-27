import 'package:daily_reading/models/daily_entry.dart';
import 'package:flutter_test/flutter_test.dart';

DailyEntry _build(DateTime date) => DailyEntry(
  id: 'photo-1',
  imageUrl: 'https://example.com/regular.jpg',
  thumbUrl: 'https://example.com/thumb.jpg',
  cardImageUrl: 'https://example.com/card.jpg',
  quote: '把普通的日子，过成值得收藏的瞬间。',
  quoteTag: '治愈',
  photographer: 'Someone',
  photographerUrl: 'https://unsplash.com/@someone',
  downloadLocation: null,
  colorValue: 0xFF2C2723,
  date: date,
);

void main() {
  test('期号按当年第几天计算', () {
    expect(_build(DateTime(2026, 1, 1)).issue, 1);
    expect(_build(DateTime(2026, 11, 26)).issueText, 'NO.330');
  });

  test('日期与星期格式化正确', () {
    final entry = _build(DateTime(2026, 11, 26));
    expect(entry.dateText, '2026.11.26');
    expect(entry.weekdayText, '星期四');
    expect(entry.shortDateText, '11.26');
  });

  test('本地缓存序列化后可完整还原', () {
    final entry = _build(DateTime(2026, 11, 26));
    final restored = DailyEntry.fromJson(entry.toJson());

    expect(restored.id, entry.id);
    expect(restored.quote, entry.quote);
    expect(restored.quoteTag, entry.quoteTag);
    expect(restored.photographerUrl, entry.photographerUrl);
    expect(restored.date, entry.date);
  });
}
