import 'package:flutter/material.dart';

import '../generated/assets.dart';
import 'common_image.dart';

/// 通用状态插画：空数据 / 错误 / 完成
enum StatusIllustrationKind { empty, error, done }

class StatusIllustration extends StatelessWidget {
  const StatusIllustration({
    super.key,
    required this.kind,
    this.width = 168,
    this.height,
  });

  final StatusIllustrationKind kind;
  final double width;
  final double? height;

  AssetGenImage get _asset => switch (kind) {
        StatusIllustrationKind.empty => Assets.images.commonEmotyData,
        StatusIllustrationKind.error => Assets.images.commonError,
        StatusIllustrationKind.done => Assets.images.commonDone,
      };

  @override
  Widget build(BuildContext context) {
    return CommonImage(
      _asset,
      width: width,
      height: height ?? width * 0.8,
      fit: BoxFit.contain,
    );
  }
}
