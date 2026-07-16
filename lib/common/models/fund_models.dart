class FundValuation {
  const FundValuation({
    required this.code,
    required this.name,
    required this.navDate,
    required this.nav,
    required this.estimatedNav,
    required this.estimatedChangePercent,
    required this.estimateTime,
  });

  final String code;
  final String name;
  final String navDate;
  final double nav;
  final double estimatedNav;
  final double estimatedChangePercent;
  final String estimateTime;

  bool get isUp => estimatedChangePercent >= 0;

  FundValuation copyWith({
    String? code,
    String? name,
    String? navDate,
    double? nav,
    double? estimatedNav,
    double? estimatedChangePercent,
    String? estimateTime,
  }) {
    return FundValuation(
      code: code ?? this.code,
      name: name ?? this.name,
      navDate: navDate ?? this.navDate,
      nav: nav ?? this.nav,
      estimatedNav: estimatedNav ?? this.estimatedNav,
      estimatedChangePercent: estimatedChangePercent ?? this.estimatedChangePercent,
      estimateTime: estimateTime ?? this.estimateTime,
    );
  }
}

class NavPoint {
  const NavPoint({required this.date, required this.value, this.changePercent});

  final DateTime date;
  final double value;
  final double? changePercent;
}

class IntradayPoint {
  const IntradayPoint({
    required this.time,
    required this.value,
    required this.changePercent,
  });

  final String time;
  final double value;
  final double changePercent;
}

class FundHolding {
  const FundHolding({
    required this.code,
    required this.name,
    required this.weight,
    this.changePercent,
    this.changeType,
    this.market,
  });

  final String code;
  final String name;
  final double weight;
  final double? changePercent;
  final String? changeType;
  final String? market;

  bool get isUp => (changePercent ?? 0) >= 0;
}

class FundHoldingsSnapshot {
  const FundHoldingsSnapshot({
    required this.items,
    this.reportDate,
  });

  final List<FundHolding> items;
  final String? reportDate;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
}

/// 基金搜索联想结果
class FundSearchHit {
  const FundSearchHit({
    required this.code,
    required this.name,
    this.pinyin = '',
    this.typeLabel = '',
  });

  final String code;
  final String name;

  /// 拼音缩写，如 YFDXFHYGP
  final String pinyin;

  /// 类型文案，如 混合型-偏股 / 基金
  final String typeLabel;
}

/// 图表周期
enum ChartPeriod {
  intraday('分时'),
  month1('近1个月'),
  month3('近3个月'),
  month6('近6个月'),
  year1('近1年'),
  year3('近3年'),
  sinceInception('成立以来');

  const ChartPeriod(this.label);
  final String label;

  bool get isIntraday => this == ChartPeriod.intraday;
}

class WatchFund {
  const WatchFund({
    required this.code,
    required this.name,
    this.positionAmount,
    this.costAmount,
    this.sortIndex = 0,
    this.groupId = WatchGroup.defaultId,
  });

  final String code;
  final String name;

  /// 持仓金额 / 当前市值（人民币），可选
  final double? positionAmount;

  /// 成本金额（投入本金），可选；用于总收益
  final double? costAmount;
  final int sortIndex;

  /// 所属分组；默认 [WatchGroup.defaultId]
  final String groupId;

  bool get hasPosition => positionAmount != null && positionAmount! > 0;
  bool get hasCost => costAmount != null && costAmount! > 0;

  WatchFund copyWith({
    String? code,
    String? name,
    double? positionAmount,
    double? costAmount,
    int? sortIndex,
    String? groupId,
    bool clearPosition = false,
    bool clearCost = false,
  }) {
    return WatchFund(
      code: code ?? this.code,
      name: name ?? this.name,
      positionAmount:
          clearPosition ? null : (positionAmount ?? this.positionAmount),
      costAmount: clearCost ? null : (costAmount ?? this.costAmount),
      sortIndex: sortIndex ?? this.sortIndex,
      groupId: groupId ?? this.groupId,
    );
  }
}

/// 自选分组
class WatchGroup {
  const WatchGroup({
    required this.id,
    required this.name,
    this.sortIndex = 0,
  });

  static const defaultId = 'default';
  static const allId = '__all__';

  final String id;
  final String name;
  final int sortIndex;

  bool get isDefault => id == defaultId;

  WatchGroup copyWith({String? id, String? name, int? sortIndex}) {
    return WatchGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      sortIndex: sortIndex ?? this.sortIndex,
    );
  }

  static const defaultGroup = WatchGroup(
    id: defaultId,
    name: '默认',
    sortIndex: 0,
  );
}

/// 自选列表展示模式
enum WatchlistDisplayMode {
  nav('净值展示'),
  profit('收益展示');

  const WatchlistDisplayMode(this.label);
  final String label;
}

/// 自选排序
enum WatchlistSort {
  manual('手动顺序'),
  changeDesc('涨跌幅从高到低'),
  changeAsc('涨跌幅从低到高'),
  pnlDesc('估算盈亏从高到低'),
  pnlAsc('估算盈亏从低到高'),
  nameAsc('名称 A→Z');

  const WatchlistSort(this.label);
  final String label;
}

