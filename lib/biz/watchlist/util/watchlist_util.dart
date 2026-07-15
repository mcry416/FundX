import '../../../common/models/fund_models.dart';

/// 页面业务：校验输入、格式化输出、估算盈亏
class WatchlistUtil {
  WatchlistUtil._();

  static final _codeRe = RegExp(r'^\d{6}$');

  /// 输入：原始代码 → 输出：校验错误文案；null 表示通过
  static String? validateFundCode(String raw) {
    final code = raw.trim();
    if (!_codeRe.hasMatch(code)) {
      return '请输入 6 位基金代码，例如 110022';
    }
    return null;
  }

  static String normalizeCode(String raw) => raw.trim();

  static String formatChangePercent(double value) {
    final sign = value >= 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}%';
  }

  static String formatNav(double value) => value.toStringAsFixed(4);

  static String formatMoney(double value, {int fractionDigits = 2}) {
    final sign = value > 0 ? '+' : '';
    // 负数自带 -
    return value >= 0
        ? '$sign${value.toStringAsFixed(fractionDigits)}'
        : value.toStringAsFixed(fractionDigits);
  }

  static String formatAmount(double value) => value.toStringAsFixed(2);

  /// 当日实时收益 ≈ 持仓金额 × 估算涨跌幅
  static double? todayRealtimePnl(double? positionAmount, double? changePercent) {
    return estimatedPnl(positionAmount, changePercent);
  }

  /// 兼容旧命名
  static double? estimatedPnl(double? positionAmount, double? changePercent) {
    if (positionAmount == null || positionAmount <= 0 || changePercent == null) {
      return null;
    }
    return positionAmount * changePercent / 100;
  }

  /// 昨日收益 ≈ 持仓金额 × 最近公布净值日涨跌幅
  static double? yesterdayPnl(double? positionAmount, double? yesterdayChangePercent) {
    return estimatedPnl(positionAmount, yesterdayChangePercent);
  }

  /// 总收益 = 持仓市值 − 成本；缺任一字段则无法计算
  static double? totalPnl(double? positionAmount, double? costAmount) {
    if (positionAmount == null ||
        positionAmount <= 0 ||
        costAmount == null ||
        costAmount <= 0) {
      return null;
    }
    return positionAmount - costAmount;
  }

  static String valuationSubtitle(FundValuation v) {
    final time = v.estimateTime.isEmpty ? v.navDate : v.estimateTime;
    return '净值 ${formatNav(v.nav)} · $time';
  }

  static List<WatchFund> sortedFunds({
    required List<WatchFund> funds,
    required Map<String, FundValuation> valuations,
    required WatchlistSort sort,
    Map<String, double> yesterdayChangePercents = const {},
  }) {
    final list = [...funds];
    int cmpNullable(num? a, num? b) {
      if (a == null && b == null) return 0;
      if (a == null) return 1;
      if (b == null) return -1;
      return a.compareTo(b);
    }

    switch (sort) {
      case WatchlistSort.manual:
        list.sort((a, b) {
          final c = a.sortIndex.compareTo(b.sortIndex);
          return c != 0 ? c : a.code.compareTo(b.code);
        });
      case WatchlistSort.changeDesc:
        list.sort((a, b) {
          final av = valuations[a.code]?.estimatedChangePercent;
          final bv = valuations[b.code]?.estimatedChangePercent;
          return cmpNullable(bv, av);
        });
      case WatchlistSort.changeAsc:
        list.sort((a, b) {
          final av = valuations[a.code]?.estimatedChangePercent;
          final bv = valuations[b.code]?.estimatedChangePercent;
          return cmpNullable(av, bv);
        });
      case WatchlistSort.pnlDesc:
        list.sort((a, b) {
          final ap = estimatedPnl(
            a.positionAmount,
            valuations[a.code]?.estimatedChangePercent,
          );
          final bp = estimatedPnl(
            b.positionAmount,
            valuations[b.code]?.estimatedChangePercent,
          );
          return cmpNullable(bp, ap);
        });
      case WatchlistSort.pnlAsc:
        list.sort((a, b) {
          final ap = estimatedPnl(
            a.positionAmount,
            valuations[a.code]?.estimatedChangePercent,
          );
          final bp = estimatedPnl(
            b.positionAmount,
            valuations[b.code]?.estimatedChangePercent,
          );
          return cmpNullable(ap, bp);
        });
      case WatchlistSort.nameAsc:
        list.sort((a, b) => a.name.compareTo(b.name));
    }
    return list;
  }
}
