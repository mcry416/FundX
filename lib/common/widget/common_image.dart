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

  String get _resolvedPath {
    final p = path ?? asset?.path;
    assert(p != null && p.isNotEmpty, 'CommonImage 需要 asset 或 path');
    return p!;
  }

  @override
  Widget build(BuildContext context) {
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
      filterQuality: filterQuality,
      gaplessPlayback: gaplessPlayback,
      matchTextDirection: matchTextDirection,
      isAntiAlias: isAntiAlias,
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
