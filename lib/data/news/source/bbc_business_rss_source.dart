import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../core/news_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// BBC Business RSS（无 Key，英语）
class BbcBusinessRssSource implements NewsSource {
  BbcBusinessRssSource(this._dio);

  final Dio _dio;

  @override
  String get id => 'bbc_business_rss';

  @override
  Future<List<NewsItem>> fetch(NewsQuery query) async {
    const url = 'https://feeds.bbci.co.uk/news/business/rss.xml';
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
        source: 'BBC Business',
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
