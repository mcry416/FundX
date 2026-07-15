import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../core/news_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// Yahoo Finance RSS（无 Key，英语为主）
class YahooFinanceRssSource implements NewsSource {
  YahooFinanceRssSource(this._dio);

  final Dio _dio;

  @override
  String get id => 'yahoo_finance_rss';

  @override
  Future<List<NewsItem>> fetch(NewsQuery query) async {
    const url = 'https://finance.yahoo.com/news/rssindex';
    FundLog.d('news $id GET $url');
    try {
      final res = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'application/rss+xml, application/xml, text/xml'},
        ),
      );
      final items = NewsParse.fromRss(
        xmlText: res.data ?? '',
        source: 'Yahoo Finance',
        language: 'en',
        limit: 20,
      );
      FundLog.i('news $id ok count=${items.length}');
      return items;
    } catch (e, st) {
      FundLog.e('news $id failed', error: e, stack: st);
      return const [];
    }
  }
}
