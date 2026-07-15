import '../../../common/util/fund_log.dart';
import '../core/news_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// 新闻仓库：聚合多源、去重排序（均为免 Key 公开源）
class NewsRepository {
  NewsRepository({required List<NewsSource> sources}) : _sources = sources;

  final List<NewsSource> _sources;

  Future<List<NewsItem>> fetchForFund(NewsQuery query) async {
    FundLog.i(
      'news repo start fund=${query.fundCode} holdings=${query.holdingCodes.length} '
      'sources=${_sources.map((e) => e.id).join(',')}',
    );
    final chunks = await Future.wait(
      _sources.map((s) async {
        try {
          return await s.fetch(query);
        } catch (e, st) {
          FundLog.e('news repo source=${s.id}', error: e, stack: st);
          return const <NewsItem>[];
        }
      }),
    );
    final merged = NewsParse.dedupeAndSort(chunks.expand((e) => e).toList());
    FundLog.i('news repo done total=${merged.length}');
    return merged;
  }
}
