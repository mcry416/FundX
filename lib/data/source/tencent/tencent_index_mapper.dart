import '../../../common/models/fund_models.dart';
import '../../../common/models/market_index.dart';
import 'tencent_index_keys.dart';

/// 解析腾讯财经 `qt.gtimg.cn` 指数快照（对齐开源 parseIndexRaw / parseGlobalIndexRaw）
class TencentIndexMapper {
  TencentIndexMapper._();

  /// 整段响应：多行 `v_code="...";`
  static List<MarketIndexQuote> parseResponse(
    String body, {
    required List<TencentIndexKey> keys,
  }) {
    final vars = <String, String>{};
    final re = RegExp(r'v_([^=]+)="([^"]*)"');
    for (final m in re.allMatches(body)) {
      vars[m.group(1)!] = m.group(2)!;
    }

    final out = <MarketIndexQuote>[];
    for (final key in keys) {
      final raw = vars[key.code];
      if (raw == null || raw.isEmpty) continue;
      final quote = key.isGlobal
          ? parseGlobalIndexQuote(raw, key: key)
          : parseIndexQuote(raw, key: key);
      if (quote != null) out.add(quote);
    }
    return out;
  }

  /// A 股 / 美股 / 港股等：~ 分隔
  static MarketIndexQuote? parseIndexQuote(
    String data, {
    required TencentIndexKey key,
  }) {
    final parts = data.split('~');
    if (parts.length < 33) return null;
    final price = double.tryParse(parts[3]);
    if (price == null) return null;
    final change = double.tryParse(parts[31]) ?? 0;
    final changePercent = double.tryParse(parts[32]) ?? 0;
    return MarketIndexQuote(
      code: key.code,
      name: key.name,
      price: price,
      change: change,
      changePercent: changePercent,
      prevClose: _d(parts, 4),
      open: _d(parts, 5),
      high: _d(parts, 33),
      low: _d(parts, 34),
      volume: _d(parts, 36),
      amount: _d(parts, 37),
      updateTime: _s(parts, 30),
    );
  }

  /// 全球指数 gz*：字段更短，涨跌在 4 / 5
  static MarketIndexQuote? parseGlobalIndexQuote(
    String data, {
    required TencentIndexKey key,
  }) {
    final parts = data.split('~');
    if (parts.length < 6) return null;
    final price = double.tryParse(parts[3]);
    if (price == null) return null;
    final change = double.tryParse(parts[4]) ?? 0;
    final changePercent = double.tryParse(parts[5]) ?? 0;
    return MarketIndexQuote(
      code: key.code,
      name: key.name,
      price: price,
      change: change,
      changePercent: changePercent,
      updateTime: _s(parts, 2),
    );
  }

  /// 兼容旧调用
  static ({double price, double change, double changePercent})? parseIndexRaw(
    String data,
  ) {
    final parts = data.split('~');
    if (parts.length < 33) return null;
    final price = double.tryParse(parts[3]);
    if (price == null) return null;
    final change = double.tryParse(parts[31]) ?? 0;
    final changePercent = double.tryParse(parts[32]) ?? 0;
    return (price: price, change: change, changePercent: changePercent);
  }

  static ({double price, double change, double changePercent})? parseGlobalIndexRaw(
    String data,
  ) {
    final parts = data.split('~');
    if (parts.length < 6) return null;
    final price = double.tryParse(parts[3]);
    if (price == null) return null;
    final change = double.tryParse(parts[4]) ?? 0;
    final changePercent = double.tryParse(parts[5]) ?? 0;
    return (price: price, change: change, changePercent: changePercent);
  }

  /// 分时：`["0930 3912.38 量 额", ...]`，涨跌相对昨收
  static List<IntradayPoint> parseMinutePoints(
    List<dynamic> rows, {
    required double prevClose,
  }) {
    final points = <IntradayPoint>[];
    for (final row in rows) {
      if (row is! String) continue;
      final parts = row.trim().split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final rawTime = parts[0];
      final price = double.tryParse(parts[1]);
      if (price == null) continue;
      final hhmm = _formatHhmm(rawTime);
      final chg = prevClose > 0 ? (price - prevClose) / prevClose * 100 : 0.0;
      points.add(IntradayPoint(time: hhmm, value: price, changePercent: chg));
    }
    return points;
  }

  /// 日/周/月 K：`[date, open, close, high, low, volume]`
  static List<NavPoint> parseKlineClosePoints(List<dynamic> rows) {
    final points = <NavPoint>[];
    double? prevClose;
    for (final row in rows) {
      if (row is! List || row.length < 3) continue;
      final dateStr = row[0]?.toString() ?? '';
      final close = double.tryParse(row[2]?.toString() ?? '');
      if (close == null) continue;
      final date = DateTime.tryParse(dateStr);
      if (date == null) continue;
      final chg = prevClose != null && prevClose > 0
          ? (close - prevClose) / prevClose * 100
          : null;
      points.add(NavPoint(date: date, value: close, changePercent: chg));
      prevClose = close;
    }
    return points;
  }

  static double? _d(List<String> parts, int i) {
    if (i >= parts.length) return null;
    final v = double.tryParse(parts[i]);
    if (v == null || v == 0) return null;
    return v;
  }

  static String? _s(List<String> parts, int i) {
    if (i >= parts.length) return null;
    final v = parts[i].trim();
    return v.isEmpty ? null : v;
  }

  static String _formatHhmm(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 4) {
      return '${digits.substring(0, 2)}:${digits.substring(2, 4)}';
    }
    if (digits.length == 3) {
      return '0${digits.substring(0, 1)}:${digits.substring(1, 3)}';
    }
    return raw;
  }
}
