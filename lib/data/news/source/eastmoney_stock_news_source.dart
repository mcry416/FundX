import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../../core/fund_parse.dart';
import '../core/news_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// 东财个股/相关资讯（按重仓股代码，无 Key）
class EastmoneyStockNewsSource implements NewsSource {
  EastmoneyStockNewsSource(this._dio);

  final Dio _dio;

  @override
  String get id => 'eastmoney_stock_news';

  @override
  Future<List<NewsItem>> fetch(NewsQuery query) async {
    final targets = query.holdingCodes.take(5).toList();
    if (targets.isEmpty) return const [];

    final results = await Future.wait(
      targets.map((h) => _fetchOne(h.code, h.market, h.name)),
    );
    return results.expand((e) => e).toList();
  }

  Future<List<NewsItem>> _fetchOne(
    String code,
    String? market,
    String name,
  ) async {
    final symbol = NewsParse.eastmoneyMarketSymbol(code, market);
    if (symbol == null) return const [];
    final url =
        'https://emweb.securities.eastmoney.com/PC_HSF10/NewsBulletin/PageAjax'
        '?code=$symbol&type=1&pageNum=1&pageSize=8';
    FundLog.d('news $id GET $url');
    try {
      final res = await _dio.get<dynamic>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final root = FundParse.asJsonMap(res.data);
      if (root == null) return const [];
      final gszx = root['gszx'];
      if (gszx is! Map) return const [];
      final data = gszx['data'];
      if (data is! Map) return const [];
      final itemsRaw = data['items'];
      if (itemsRaw is! List) return const [];
      final out = <NewsItem>[];
      for (final row in itemsRaw) {
        if (row is! Map) continue;
        final title = (row['title'] ?? '').toString().trim();
        final link = (row['uniqueUrl'] ?? row['url'] ?? '').toString().trim();
        if (title.isEmpty || link.isEmpty) continue;
        out.add(
          NewsItem(
            id: '${id}_${row['code'] ?? link.hashCode}',
            title: FundParse.stripHtml(title),
            url: link.startsWith('http') ? link : 'https:$link',
            source: '东财·$name',
            publishedAt: DateTime.tryParse((row['datetime'] ?? '').toString()),
            language: 'zh',
            relatedCode: code,
          ),
        );
      }
      FundLog.i('news $id $symbol ok count=${out.length}');
      return out;
    } catch (e, st) {
      FundLog.e('news $id $symbol failed', error: e, stack: st);
      return const [];
    }
  }
}
