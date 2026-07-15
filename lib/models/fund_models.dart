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
