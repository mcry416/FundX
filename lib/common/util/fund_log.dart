import 'package:flutter/foundation.dart';

/// 日志等级（用于筛选与着色）
enum FundLogLevel {
  debug,
  info,
  warn,
  error;

  String get label => switch (this) {
        FundLogLevel.debug => 'Debug',
        FundLogLevel.info => 'Info',
        FundLogLevel.warn => 'Warn',
        FundLogLevel.error => 'Error',
      };

  String get short => switch (this) {
        FundLogLevel.debug => 'D',
        FundLogLevel.info => 'I',
        FundLogLevel.warn => 'W',
        FundLogLevel.error => 'E',
      };
}

class FundLogEntry {
  const FundLogEntry({
    required this.time,
    required this.level,
    required this.tag,
    required this.message,
    this.detail,
  });

  final DateTime time;
  final FundLogLevel level;
  final String tag;
  final String message;
  final String? detail;
}

/// 统一前缀，方便在 Android Studio / Xcode / `flutter run` 里过滤：FundX
/// 同时写入内存环形缓冲，供「调试日志」页展示与按等级筛选。
class FundLog {
  FundLog._();

  static const int maxEntries = 800;
  static const String defaultTag = 'FundX';

  static final List<FundLogEntry> _entries = <FundLogEntry>[];

  /// 变更序号：调试页用 [ListenableBuilder] / [ValueListenableBuilder] 监听
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static List<FundLogEntry> get entries => List<FundLogEntry>.unmodifiable(_entries);

  static List<FundLogEntry> filtered({FundLogLevel? minLevel}) {
    if (minLevel == null) return entries;
    return _entries.where((e) => e.level.index >= minLevel.index).toList(growable: false);
  }

  static void clear() {
    _entries.clear();
    revision.value++;
  }

  static void d(String message, {String tag = defaultTag}) {
    _emit(FundLogLevel.debug, message, tag: tag);
  }

  static void i(String message, {String tag = defaultTag}) {
    _emit(FundLogLevel.info, message, tag: tag);
  }

  static void w(String message, {String tag = defaultTag}) {
    _emit(FundLogLevel.warn, message, tag: tag);
  }

  static void e(
    String message, {
    Object? error,
    StackTrace? stack,
    String tag = defaultTag,
  }) {
    final detail = StringBuffer();
    if (error != null) detail.writeln('detail=$error');
    if (stack != null) detail.writeln('stack=\n$stack');
    _emit(
      FundLogLevel.error,
      message,
      tag: tag,
      detail: detail.isEmpty ? null : detail.toString().trimRight(),
    );
  }

  static void _emit(
    FundLogLevel level,
    String message, {
    required String tag,
    String? detail,
  }) {
    final entry = FundLogEntry(
      time: DateTime.now(),
      level: level,
      tag: tag,
      message: message,
      detail: detail,
    );
    _entries.add(entry);
    if (_entries.length > maxEntries) {
      _entries.removeRange(0, _entries.length - maxEntries);
    }
    revision.value++;

    final prefix = '[$tag][${level.short}]';
    debugPrint('$prefix $message');
    if (detail != null && detail.isNotEmpty) {
      for (final line in detail.split('\n')) {
        debugPrint('$prefix $line');
      }
    }
  }
}
