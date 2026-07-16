import 'package:flutter/material.dart';

/// 与 pubspec.yaml fonts.family 保持一致
///
/// 字重映射：
/// - AlibabaSans：Regular 400 / Medium 500 / Heavy 700–900
/// - DIN：Regular 400 / DINPro-Medium 500 / Bold 700–900
abstract final class AppFonts {
  static const alibabaSans = 'AlibabaSans';
  static const din = 'DIN';
}

/// App 级文字样式
/// - 中文正文：AlibabaSans
/// - 数字 / 字母：DIN（缺字回退 AlibabaSans，便于「中文+数字」混排）
abstract final class AppTextStyles {
  static const _dinFallback = [AppFonts.alibabaSans];
  static const _sansFallback = [AppFonts.din];

  /// 正文（中文优先）
  static TextStyle body({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: AppFonts.alibabaSans,
      fontFamilyFallback: _sansFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// 标题（中文优先）
  static TextStyle title({
    double fontSize = 17,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return body(fontSize: fontSize, fontWeight: fontWeight, color: color);
  }

  /// 辅助说明（中文优先）
  static TextStyle caption({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return body(fontSize: fontSize, fontWeight: fontWeight, color: color);
  }

  /// 数字 / 字母（DIN）；含少量中文时自动回退 AlibabaSans
  static TextStyle number({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: AppFonts.din,
      fontFamilyFallback: _dinFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// 基金代码
  static TextStyle code({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return number(fontSize: fontSize, fontWeight: fontWeight, color: color);
  }

  /// 列表/详情里的估值大数字
  static TextStyle metric({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return number(fontSize: fontSize, fontWeight: fontWeight, color: color);
  }

  /// 涨跌幅等次级数字
  static TextStyle metricSecondary({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return number(fontSize: fontSize, fontWeight: fontWeight, color: color);
  }

  /// 图表轴 / tooltip
  static TextStyle chart({
    double fontSize = 11,
    Color? color,
  }) {
    return number(
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
      color: color ?? Colors.grey,
    );
  }
}
