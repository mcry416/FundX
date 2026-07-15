import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../core/news_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// Google News RSS（无 Key，多语言）
class GoogleNewsRssSource implements NewsSource {
  GoogleNewsRssSource(this._dio);

  final Dio _dio;

  @override
  String get id => 'google_news_rss';

  static const _langs = <({String hl, String gl, String ceid, String lang})>[
    (hl: 'en-US', gl: 'US', ceid: 'US:en', lang: 'en'),
    (hl: 'ja', gl: 'JP', ceid: 'JP:ja', lang: 'ja'),
    (hl: 'ko', gl: 'KR', ceid: 'KR:ko', lang: 'ko'),
    (hl: 'fr', gl: 'FR', ceid: 'FR:fr', lang: 'fr'),
    (hl: 'es-419', gl: 'MX', ceid: 'MX:es-419', lang: 'es'),
  ];

  @override
  Future<List<NewsItem>> fetch(NewsQuery query) async {
    final q = Uri.encodeQueryComponent(
      '"${query.fundName}" OR ETF OR "mutual fund" OR ${query.fundCode}',
    );
    final results = await Future.wait(
      _langs.map((l) => _fetchLang(q, l)),
    );
    return results.expand((e) => e).toList();
  }

  Future<List<NewsItem>> _fetchLang(
    String encodedQuery,
    ({String hl, String gl, String ceid, String lang}) l,
  ) async {
    final url =
        'https://news.google.com/rss/search?q=$encodedQuery&hl=${l.hl}&gl=${l.gl}&ceid=${Uri.encodeComponent(l.ceid)}';
    FundLog.d('news $id GET lang=${l.lang}');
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
        source: 'Google News',
        language: l.lang,
        limit: 8,
      );
      FundLog.i('news $id lang=${l.lang} count=${items.length}');
      return items;
    } catch (e, st) {
      FundLog.e('news $id lang=${l.lang} failed', error: e, stack: st);
      return const [];
    }
  }
}
