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
  const WatchFund({required this.code, required this.name});

  final String code;
  final String name;

  Map<String, dynamic> toJson() => {'code': code, 'name': name};

  factory WatchFund.fromJson(Map<String, dynamic> json) {
    return WatchFund(
      code: json['code'] as String,
      name: (json['name'] as String?) ?? json['code'] as String,
    );
  }
}
