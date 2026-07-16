/// 大盘指数快照（腾讯财经 qt.gtimg.cn）
class MarketIndexQuote {
  const MarketIndexQuote({
    required this.code,
    required this.name,
    required this.price,
    required this.change,
    required this.changePercent,
    this.prevClose,
    this.open,
    this.high,
    this.low,
    this.volume,
    this.amount,
    this.updateTime,
  });

  /// 腾讯 q= 参数，如 sh000001 / usIXIC / gzN225
  final String code;
  final String name;
  final double price;
  final double change;
  final double changePercent;

  /// 昨收
  final double? prevClose;

  /// 今开
  final double? open;

  /// 最高 / 最低
  final double? high;
  final double? low;

  /// 成交量（手或股，源站原样）
  final double? volume;

  /// 成交额（A 股多为万元量级，美股多为原币）
  final double? amount;

  /// 行情更新时间原文，如 20260716092601 或 2026-07-15 17:15:59
  final String? updateTime;

  bool get isUp => changePercent >= 0;

  /// 全球指数（gz*）字段极简，通常无分时/K 线
  bool get supportsChart => !code.startsWith('gz');
}

/// 大盘详情图周期
enum MarketChartPeriod {
  intraday('分时'),
  month1('近1月'),
  month3('近3月'),
  year1('近1年');

  const MarketChartPeriod(this.label);
  final String label;

  bool get isIntraday => this == MarketChartPeriod.intraday;
}
