import 'dart:async';
import 'package:airdrop/theme/color.dart';
import 'package:airdrop/services/bybugdb_bridge.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'dart:typed_data';
import 'package:http/http.dart' as http;

String parseURL(String url) {
  return url;
}

class ImageNetworks extends StatefulWidget {
  final String urlsa;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;

  const ImageNetworks(
    this.urlsa, {
    super.key,
    this.fit,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  @override
  State<ImageNetworks> createState() => _PersistentImageState();
}

class _ImgLimiter {
  static int _active = 0;
  static final List<Completer<void>> _queue = [];
  static Future<void> acquire() async {
    if (_active < 4) {
      _active++;
      return;
    }
    final c = Completer<void>();
    _queue.add(c);
    await c.future;
  }

  static void release() {
    if (_queue.isNotEmpty) {
      _queue.removeAt(0).complete();
    } else {
      _active--;
    }
  }
}

class _PersistentImageState extends State<ImageNetworks> {
  static final Map<String, Uint8List> _cache = {};
  static const int _maxCache = 40;
  Uint8List? _bytes;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(ImageNetworks oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (parseURL(widget.urlsa) != parseURL(oldWidget.urlsa)) {
      _bytes = null;
      _error = false;
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    final url = parseURL(widget.urlsa);
    if (_cache.containsKey(url)) {
      final b = _cache.remove(url)!;
      _cache[url] = b;
      _bytes = b;
      if (mounted) setState(() {});
      return;
    }
    await _ImgLimiter.acquire();
    try {
      if (!mounted) return;
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        },
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        _bytes = response.bodyBytes;
        _cache[url] = _bytes!;
        while (_cache.length > _maxCache) {
          _cache.remove(_cache.keys.first);
        }
      } else {
        _error = true;
      }
    } catch (_) {
      _error = true;
    } finally {
      _ImgLimiter.release();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null) {
      return Image.memory(
        _bytes!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        cacheWidth: 700,
        gaplessPlayback: true,
        errorBuilder: (c, e, s) =>
            widget.errorWidget ??
            Icon(Icons.broken_image, size: widget.width ?? 40),
      );
    } else if (_error) {
      return widget.errorWidget ??
          Icon(Icons.broken_image, size: widget.width ?? 40);
    } else {
      return widget.placeholder ??
          SizedBox(
            width: widget.width,
            height: widget.height,
            child: Center(
              child: CupertinoActivityIndicator(
                color: Colors.white.withOpacity(0.5),
                radius: 6,
              ),
            ),
          );
    }
  }
}

class AirdroptourImage extends StatelessWidget {
  final String name;
  final Color? color;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;
  const AirdroptourImage(
    this.name, {
    super.key,
    this.fit,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (name.startsWith("http")) {
      return ImageNetworks(
        name,
        errorWidget: errorWidget,
        fit: fit,
        height: height,
        placeholder: placeholder,
        width: width,
      );
    } else {
      if (name.isEmpty) {
        return SizedBox();
      } else {
        return Image.asset(
          name,
          errorBuilder: (context, error, stackTrace) {
            return errorWidget ??
                SizedBox(
                  width: width,
                  height: height,
                  child: Placeholder(color: defaultColor),
                );
          },
          fit: fit,
          height: height,
          width: width,
          color: color,
        );
      }
    }
  }
}
