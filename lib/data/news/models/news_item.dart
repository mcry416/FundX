class NewsItem {
  const NewsItem({
    required this.id,
    required this.title,
    required this.url,
    required this.source,
    this.summary,
    this.publishedAt,
    this.language,
    this.relatedCode,
  });

  final String id;
  final String title;
  final String url;
  final String source;
  final String? summary;
  final DateTime? publishedAt;
  final String? language;
  final String? relatedCode;
}

class NewsQuery {
  const NewsQuery({
    required this.fundCode,
    required this.fundName,
    this.holdingCodes = const [],
  });

  final String fundCode;
  final String fundName;

  /// (code, market, name)
  final List<({String code, String? market, String name})> holdingCodes;
}
