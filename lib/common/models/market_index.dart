/// 大盘指数快照（腾讯财经 qt.gtimg.cn）
class MarketIndexQuote {
  const MarketIndexQuote({
    required this.code,
    required this.name,
    required this.price,
    required this.change,
    required this.changePercent,
  });

  /// 腾讯 q= 参数，如 sh000001 / usIXIC / gzN225
  final String code;
  final String name;
  final double price;
  final double change;
  final double changePercent;

  bool get isUp => changePercent >= 0;
}
