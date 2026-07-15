import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../../core/fund_parse.dart';
import '../core/news_source.dart';
import '../models/news_item.dart';

/// 东财财经快讯（无 Key）
class EastmoneyKuaixunSource implements NewsSource {
  EastmoneyKuaixunSource(this._dio);

  final Dio _dio;

  @override
  String get id => 'eastmoney_kuaixun';

  @override
  Future<List<NewsItem>> fetch(NewsQuery query) async {
    // 102 = 财经频道快讯常见入口
    final url =
        'https://newsapi.eastmoney.com/kuaixun/v1/getlist_102_ajaxResult_30_1_.html';
    FundLog.d('news $id GET $url');
    try {
      final res = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final raw = (res.data ?? '').trim();
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start < 0 || end <= start) return const [];
      final json = jsonDecode(raw.substring(start, end + 1));
      if (json is! Map) return const [];
      final list = json['LivesList'];
      if (list is! List) return const [];
      final items = <NewsItem>[];
      for (final row in list) {
        if (row is! Map) continue;
        final title = (row['title'] ?? '').toString().trim();
        final urlW = (row['url_w'] ?? row['url_m'] ?? row['url_unique'] ?? '')
            .toString()
            .trim();
        if (title.isEmpty || urlW.isEmpty) continue;
        final id = (row['newsid'] ?? row['id'] ?? urlW).toString();
        DateTime? time;
        final show = row['showtime']?.toString();
        if (show != null && show.isNotEmpty) {
          time = DateTime.tryParse(show.replaceFirst(' ', 'T'));
        }
        items.add(
          NewsItem(
            id: '${this.id}_$id',
            title: FundParse.stripHtml(title),
            url: urlW,
            source: '东财快讯',
            summary: row['digest']?.toString(),
            publishedAt: time,
            language: 'zh',
          ),
        );
      }
      FundLog.i('news $id ok count=${items.length}');
      return items;
    } catch (e, st) {
      FundLog.e('news $id', error: e, stack: st);
      return const [];
    }
  }
}
