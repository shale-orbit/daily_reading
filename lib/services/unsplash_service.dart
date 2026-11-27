import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/daily_entry.dart';

class UnsplashException implements Exception {
  UnsplashException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 一张 Unsplash 照片的原始信息，短句在展示时再配对。
class UnsplashPhoto {
  const UnsplashPhoto({
    required this.id,
    required this.imageUrl,
    required this.thumbUrl,
    required this.cardImageUrl,
    required this.photographer,
    required this.photographerUrl,
    required this.downloadLocation,
    required this.colorValue,
  });

  final String id;
  final String imageUrl;
  final String thumbUrl;
  final String cardImageUrl;
  final String photographer;
  final String photographerUrl;
  final String? downloadLocation;
  final int colorValue;

  DailyEntry toEntry({required String quote, required String quoteTag}) {
    return DailyEntry(
      id: id,
      imageUrl: imageUrl,
      thumbUrl: thumbUrl,
      cardImageUrl: cardImageUrl,
      quote: quote,
      quoteTag: quoteTag,
      photographer: photographer,
      photographerUrl: photographerUrl,
      downloadLocation: downloadLocation,
      colorValue: colorValue,
      date: DateTime.now(),
    );
  }
}

/// 负责与 Unsplash API 异步交互。
///
/// 注意：`/photos/random` 在带 query 时抽样池极小（实测 8 次只有 3 张不同），
/// 因此这里改用 `/search/photos` 按随机页码批量取图，再由页面顺序消费。
class UnsplashService {
  final Random _random = Random();

  Future<List<UnsplashPhoto>> fetchPhotos({int count = ApiConfig.photosPerBatch}) async {
    final page = _random.nextInt(ApiConfig.searchMaxPage) + 1;
    final uri = Uri.parse('${ApiConfig.unsplashBaseUrl}/search/photos').replace(
      queryParameters: {
        'query': ApiConfig.searchQuery,
        'orientation': 'portrait',
        'content_filter': 'high',
        'per_page': '$count',
        'page': '$page',
      },
    );

    try {
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Client-ID ${ApiConfig.unsplashAccessKey}',
          'Accept-Version': 'v1',
        },
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 401) {
        throw UnsplashException('Access Key 无效，请检查 lib/config/api_config.dart');
      }
      if (response.statusCode == 403) {
        throw UnsplashException('请求过于频繁（每小时 50 次），请稍后再试');
      }
      if (response.statusCode != 200) {
        throw UnsplashException('图片服务开小差了（${response.statusCode}）');
      }

      final data = json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final results = (data['results'] as List<dynamic>? ?? const []);
      final photos = results
          .map((item) => _parse(item as Map<String, dynamic>))
          .whereType<UnsplashPhoto>()
          .toList();

      if (photos.isEmpty) {
        throw UnsplashException('这一页没有取到图片，请再试一次');
      }
      photos.shuffle(_random);
      return photos;
    } on UnsplashException {
      rethrow;
    } on TimeoutException {
      throw UnsplashException('网络超时，请检查网络后重试');
    } on SocketException {
      throw UnsplashException('网络未连接，请检查网络后重试');
    } on http.ClientException {
      throw UnsplashException('网络未连接，请检查网络后重试');
    } catch (error) {
      throw UnsplashException('加载失败：$error');
    }
  }

  /// 按 Unsplash 要求，用户保存图片时触发一次下载事件。
  Future<void> triggerDownload(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Client-ID ${ApiConfig.unsplashAccessKey}',
          'Accept-Version': 'v1',
        },
      ).timeout(const Duration(seconds: 10));
    } catch (_) {
      // 下载事件上报失败不影响保存结果。
    }
  }

  UnsplashPhoto? _parse(Map<String, dynamic> item) {
    final urls = item['urls'] as Map<String, dynamic>?;
    if (urls == null || urls['regular'] == null || urls['raw'] == null) {
      return null;
    }
    final user = item['user'] as Map<String, dynamic>? ?? const {};
    final links = item['links'] as Map<String, dynamic>? ?? const {};
    final userLinks = user['links'] as Map<String, dynamic>? ?? const {};

    return UnsplashPhoto(
      id: '${item['id']}',
      // 背景图用 WebP 降尺寸，下载量约为原来的三分之一，刷新更快。
      imageUrl: _withOptions(
        urls['raw'] as String,
        width: ApiConfig.bgImageWidth,
        quality: ApiConfig.bgImageQuality,
        format: 'webp',
      ),
      thumbUrl: urls['small'] as String? ?? urls['regular'] as String,
      cardImageUrl: _withOptions(
        urls['raw'] as String,
        width: ApiConfig.cardWidth,
        quality: 85,
        format: 'jpg',
      ),
      photographer: user['name'] as String? ?? 'Unsplash',
      photographerUrl: userLinks['html'] as String? ?? 'https://unsplash.com',
      downloadLocation: links['download_location'] as String?,
      colorValue: _parseColor(item['color'] as String?),
    );
  }

  String _withOptions(
    String raw, {
    required int width,
    required int quality,
    required String format,
  }) {
    final separator = raw.contains('?') ? '&' : '?';
    return '$raw${separator}w=$width&q=$quality&fm=$format&fit=max';
  }

  int _parseColor(String? hex) {
    if (hex == null || hex.length < 7) return 0xFF2C2723;
    final value = int.tryParse(hex.substring(1), radix: 16);
    return value == null ? 0xFF2C2723 : 0xFF000000 | value;
  }
}
