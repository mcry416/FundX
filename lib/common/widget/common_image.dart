import 'package:flutter/material.dart';

import '../generated/assets.dart';

/// 便捷加载本地 Assets 图片。
///
/// 推荐用法：
/// ```dart
/// CommonImage(Assets.images.fundxIcon128, width: 48)
/// CommonImage.path('assets/images/common_done.png', width: 120)
/// ```
class CommonImage extends StatelessWidget {
  const CommonImage(
    this.asset, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.color,
    this.colorBlendMode,
    this.opacity,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.filterQuality = FilterQuality.medium,
    this.gaplessPlayback = false,
    this.matchTextDirection = false,
    this.isAntiAlias = false,
    this.repeat = ImageRepeat.noRepeat,
    this.borderRadius,
    this.clipBehavior = Clip.antiAlias,
    this.errorBuilder,
    this.placeholder,
    this.animated = false,
  }) : path = null;

  /// 直接用路径字符串（不经生成类时）
  const CommonImage.path(
    String this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.color,
    this.colorBlendMode,
    this.opacity,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.filterQuality = FilterQuality.medium,
    this.gaplessPlayback = false,
    this.matchTextDirection = false,
    this.isAntiAlias = false,
    this.repeat = ImageRepeat.noRepeat,
    this.borderRadius,
    this.clipBehavior = Clip.antiAlias,
    this.errorBuilder,
    this.placeholder,
    this.animated = false,
  }) : asset = null;

  final AssetGenImage? asset;
  final String? path;

  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final Color? color;
  final BlendMode? colorBlendMode;
  final Animation<double>? opacity;
  final String? semanticLabel;
  final bool excludeFromSemantics;
  final FilterQuality filterQuality;
  final bool gaplessPlayback;
  final bool matchTextDirection;
  final bool isAntiAlias;
  final ImageRepeat repeat;
  final BorderRadius? borderRadius;
  final Clip clipBehavior;
  final ImageErrorWidgetBuilder? errorBuilder;

  /// 解码前占位；为 null 时不显示额外占位
  final Widget? placeholder;

  /// 为 true 时按动图（GIF）优化：不走 cache 宽高、低滤镜，避免只显示首帧
  final bool animated;

  String get _resolvedPath {
    final p = path ?? asset?.path;
    assert(p != null && p.isNotEmpty, 'CommonImage 需要 asset 或 path');
    return p!;
  }

  bool get _isGif => _resolvedPath.toLowerCase().endsWith('.gif');

  @override
  Widget build(BuildContext context) {
    final treatAsGif = animated || _isGif;

    Widget image = Image.asset(
      _resolvedPath,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      color: color,
      colorBlendMode: colorBlendMode,
      opacity: opacity,
      semanticLabel: semanticLabel,
      excludeFromSemantics: excludeFromSemantics,
      // GIF：不要用 medium/high 滤镜 + 勿设 cacheWidth，否则可能卡在第一帧
      filterQuality: treatAsGif ? FilterQuality.low : filterQuality,
      gaplessPlayback: treatAsGif ? true : gaplessPlayback,
      matchTextDirection: matchTextDirection,
      isAntiAlias: treatAsGif ? false : isAntiAlias,
      repeat: repeat,
      frameBuilder: placeholder == null
          ? null
          : (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded || frame != null) return child;
              return SizedBox(
                width: width,
                height: height,
                child: placeholder,
              );
            },
      errorBuilder: errorBuilder ??
          (context, error, stackTrace) {
            return SizedBox(
              width: width,
              height: height,
              child: Icon(
                Icons.broken_image_outlined,
                size: (width != null && height != null)
                    ? (width! < height! ? width! : height!) * 0.4
                    : 28,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            );
          },
    );

    if (borderRadius != null) {
      image = ClipRRect(
        borderRadius: borderRadius!,
        clipBehavior: clipBehavior,
        child: image,
      );
    }

    return image;
  }
}
