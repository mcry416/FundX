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
      final parsed = key.isGlobal ? parseGlobalIndexRaw(raw) : parseIndexRaw(raw);
      if (parsed == null) continue;
      out.add(
        MarketIndexQuote(
          code: key.code,
          name: key.name,
          price: parsed.price,
          change: parsed.change,
          changePercent: parsed.changePercent,
        ),
      );
    }
    return out;
  }

  /// A 股 / 美股 / 港股等：~ 分隔，涨跌在 31 / 32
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

  /// 全球指数 gz*：字段更短，涨跌在 4 / 5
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
}
