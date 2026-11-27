import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;

import '../app_theme.dart';
import '../config/api_config.dart';
import '../models/daily_entry.dart';
import '../services/card_composer.dart';
import '../services/unsplash_service.dart';

/// 打开保存弹窗，成功后给出提示。
Future<void> showSaveCardDialog(BuildContext context, DailyEntry entry) async {
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => SaveCardDialog(entry: entry),
  );

  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        margin: EdgeInsets.fromLTRB(22, 0, 22, 22),
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, size: 16, color: Palette.gold),
            SizedBox(width: 8),
            Text('已保存到系统相册'),
          ],
        ),
      ),
    );
  }
}

/// 保存图文：先合成卡片，再写入系统相册。
class SaveCardDialog extends StatefulWidget {
  const SaveCardDialog({super.key, required this.entry});

  final DailyEntry entry;

  @override
  State<SaveCardDialog> createState() => _SaveCardDialogState();
}

class _SaveCardDialogState extends State<SaveCardDialog> {
  Uint8List? _bytes;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _compose();
  }

  Future<void> _compose() async {
    setState(() {
      _error = null;
      _bytes = null;
    });
    try {
      final response = await http
          .get(Uri.parse(widget.entry.cardImageUrl))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw Exception('image ${response.statusCode}');
      }
      final bytes = await CardComposer.compose(
        entry: widget.entry,
        imageBytes: response.bodyBytes,
      );
      if (!mounted) return;
      setState(() => _bytes = bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '卡片生成失败，请检查网络后重试');
    }
  }

  Future<void> _save() async {
    final bytes = _bytes;
    if (bytes == null || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      var allowed = await Gal.hasAccess(toAlbum: true);
      if (!allowed) allowed = await Gal.requestAccess(toAlbum: true);
      if (!allowed) throw Exception('permission denied');

      await Gal.putImageBytes(
        bytes,
        album: ApiConfig.albumName,
        name:
            'daily_reading_${widget.entry.dateText.replaceAll('.', '')}_'
            '${widget.entry.issue}',
      );
      await UnsplashService().triggerDownload(widget.entry.downloadLocation);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '保存失败，请检查相册权限';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Palette.cream,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height - 96,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '保存图文',
                style: serifStyle(
                  size: 17,
                  color: Palette.ink,
                  weight: FontWeight.w600,
                  letterSpacing: 2.6,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '壁纸与短句合成为一张卡片，存入系统相册',
                style: sansStyle(
                  size: 10,
                  color: Palette.ink.withValues(alpha: 0.55),
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _buildPreview(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: sansStyle(
                    size: 10,
                    color: const Color(0xFFB4553F),
                    letterSpacing: 0.6,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  _dialogButton(
                    label: '取消',
                    solid: false,
                    onTap: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: 10),
                  _dialogButton(
                    label: '保存到相册',
                    solid: true,
                    busy: _saving,
                    onTap: _bytes == null || _saving ? null : _save,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    final bytes = _bytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
    }

    return Container(
      color: Palette.ink,
      alignment: Alignment.center,
      child: _error == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Palette.cream,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '正在生成卡片…',
                  style: sansStyle(
                    size: 10,
                    color: Palette.cream.withValues(alpha: 0.7),
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 26,
                  color: Palette.cream.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _compose,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Palette.cream.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      '重新生成',
                      style: sansStyle(
                        size: 10.5,
                        color: Palette.cream,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _dialogButton({
    required String label,
    required bool solid,
    required VoidCallback? onTap,
    bool busy = false,
  }) {
    return Expanded(
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: solid ? Palette.ink : const Color(0xFFF1EAE0),
              borderRadius: BorderRadius.circular(22),
            ),
            child: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Palette.cream,
                    ),
                  )
                : Text(
                    label,
                    style: sansStyle(
                      size: 12,
                      weight: solid ? FontWeight.w600 : FontWeight.w400,
                      color: solid ? Palette.cream : const Color(0xFF7C7164),
                      letterSpacing: 1.6,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
