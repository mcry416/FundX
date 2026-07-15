import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../../core/fund_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// 新浪财经滚动新闻（无 Key）
class SinaFinanceRollSource implements NewsSource {
  SinaFinanceRollSource(this._dio);

  final Dio _dio;

  @override
  String get id => 'sina_finance_roll';

  @override
  Future<List<NewsItem>> fetch(NewsQuery query) async {
    final url =
        'https://feed.mix.sina.com.cn/api/roll/get?pageid=153&lid=2516&k=&num=25&page=1';
    FundLog.d('news $id GET $url');
    try {
      final res = await _dio.get<dynamic>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final root = FundParse.asJsonMap(res.data);
      if (root == null) return const [];
      final result = root['result'];
      if (result is! Map) return const [];
      final data = result['data'];
      if (data is! List) return const [];
      final items = <NewsItem>[];
      for (final row in data) {
        if (row is! Map) continue;
        final title = (row['title'] ?? '').toString().trim();
        final link = (row['url'] ?? '').toString().trim();
        if (title.isEmpty || link.isEmpty) continue;
        DateTime? time;
        final ctime = row['ctime']?.toString();
        if (ctime != null) {
          final sec = int.tryParse(ctime);
          if (sec != null) {
            time = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
          }
        }
        items.add(
          NewsItem(
            id: '${id}_${row['docid'] ?? link.hashCode}',
            title: FundParse.stripHtml(title),
            url: link,
            source: '新浪财经',
            summary: row['intro']?.toString(),
            publishedAt: time,
            language: 'zh',
          ),
        );
      }
      FundLog.i('news $id ok count=${items.length}');
      return items;
    } catch (e, st) {
      FundLog.e('news $id failed', error: e, stack: st);
      return const [];
    }
  }
}
