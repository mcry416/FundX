import '../models/news_item.dart';

/// 免 Key 新闻源抽象
abstract class NewsSource {
  String get id;

  Future<List<NewsItem>> fetch(NewsQuery query);
}
