import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../config/api_config.dart';
import '../models/daily_entry.dart';

/// 把壁纸与短句合成为一张 1080×1440 的卡片图。
class CardComposer {
  const CardComposer._();

  static Future<Uint8List> compose({
    required DailyEntry entry,
    required Uint8List imageBytes,
  }) async {
    final width = ApiConfig.cardWidth.toDouble();
    final height = ApiConfig.cardHeight.toDouble();
    final size = Size(width, height);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final image = await _decode(imageBytes);
    _drawCover(canvas, image, size);

    // 底部压暗，保证文案可读。
    final scrim = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, height * 0.40),
        Offset(0, height),
        const [Color(0x00000000), Color(0xB3120F0E), Color(0xE60B0A09)],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawRect(
      Rect.fromLTWH(0, height * 0.40, width, height * 0.60),
      scrim,
    );

    const left = 84.0;
    const right = 84.0;
    final maxWidth = width - left - right;

    final quotePainter = TextPainter(
      text: TextSpan(
        text: entry.quote,
        style:
            serifStyle(
              size: 58,
              height: 1.72,
              letterSpacing: 3,
              color: Colors.white,
            ).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0x66000000),
                  blurRadius: 26,
                  offset: Offset(0, 3),
                ),
              ],
            ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);

    final eyebrowPainter = TextPainter(
      text: TextSpan(
        text: '今日短句',
        style: sansStyle(
          size: 24,
          letterSpacing: 10,
          color: const Color(0xCCFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final brandPainter = TextPainter(
      text: TextSpan(
        text: ApiConfig.appName,
        style: serifStyle(
          size: 30,
          letterSpacing: 8,
          color: const Color(0xF2FFFFFF),
          weight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final metaPainter = TextPainter(
      text: TextSpan(
        text: '${entry.dateText} · ${entry.issueText}',
        style: sansStyle(
          size: 24,
          letterSpacing: 2.4,
          color: const Color(0xB3FFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final watermarkTop = height - 58 - 44 - brandPainter.height;
    final creditTop = height - 58;
    final dividerY = watermarkTop - 38;
    final quoteTop = dividerY - 46 - quotePainter.height;
    final eyebrowTop = quoteTop - 56;

    final creditPainter = TextPainter(
      text: TextSpan(
        text: 'Photo by ${entry.photographer} on Unsplash',
        style: sansStyle(
          size: 18,
          letterSpacing: 0.8,
          color: const Color(0x73FFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    // 小短线 + 今日短句
    final linePaint = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final lineY = eyebrowTop + eyebrowPainter.height / 2;
    canvas.drawLine(Offset(left, lineY), Offset(left + 46, lineY), linePaint);
    eyebrowPainter.paint(canvas, Offset(left + 66, eyebrowTop));

    quotePainter.paint(canvas, Offset(left, quoteTop));

    // 细分隔线
    canvas.drawLine(
      Offset(left, dividerY),
      Offset(width - right, dividerY),
      Paint()
        ..color = const Color(0x33FFFFFF)
        ..strokeWidth = 1.4,
    );

    brandPainter.paint(canvas, Offset(left, watermarkTop));
    metaPainter.paint(
      canvas,
      Offset(width - right - metaPainter.width, watermarkTop + 8),
    );
    creditPainter.paint(canvas, Offset(left, creditTop));

    final picture = recorder.endRecording();
    final composed = await picture.toImage(
      ApiConfig.cardWidth,
      ApiConfig.cardHeight,
    );
    final data = await composed.toByteData(format: ui.ImageByteFormat.png);

    picture.dispose();
    composed.dispose();
    image.dispose();

    return data!.buffer.asUint8List();
  }

  static Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: ApiConfig.cardWidth,
    );
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  static void _drawCover(Canvas canvas, ui.Image image, Size size) {
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();
    final scale = math.max(size.width / imageWidth, size.height / imageHeight);
    final drawWidth = imageWidth * scale;
    final drawHeight = imageHeight * scale;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, imageWidth, imageHeight),
      Rect.fromLTWH(
        (size.width - drawWidth) / 2,
        (size.height - drawHeight) / 2,
        drawWidth,
        drawHeight,
      ),
      Paint()..filterQuality = FilterQuality.high,
    );
  }
}
