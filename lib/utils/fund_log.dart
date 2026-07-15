import 'package:flutter/foundation.dart';

/// 统一前缀，方便在 Android Studio / Xcode / `flutter run` 里过滤：FundX
class FundLog {
  static void i(String message, {String tag = 'FundX'}) {
    debugPrint('[$tag] $message');
  }

  static void e(String message, {Object? error, StackTrace? stack, String tag = 'FundX'}) {
    debugPrint('[$tag][ERROR] $message');
    if (error != null) {
      debugPrint('[$tag][ERROR] detail=$error');
    }
    if (stack != null) {
      debugPrint('[$tag][ERROR] stack=\n$stack');
    }
  }
}
