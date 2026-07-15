import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart' as fund_data;
import 'repository/news_repository.dart';
import 'source/bbc_business_rss_source.dart';
import 'source/eastmoney_kuaixun_source.dart';
import 'source/eastmoney_stock_news_source.dart';
import 'source/google_news_rss_source.dart';
import 'source/sina_finance_roll_source.dart';
import 'source/yahoo_finance_rss_source.dart';

final newsDioProvider = Provider<Dio>((ref) {
  // 独立 Dio：新闻站点 Referer/超时与行情略不同
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept-Language': 'en-US,en;q=0.9,zh-CN;q=0.8,zh;q=0.7,ja;q=0.6',
      },
    ),
  );
});

final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  final dio = ref.watch(newsDioProvider);
  // 也可复用行情 dio；新闻源独立实例更稳
  final marketDio = ref.watch(fund_data.dioProvider);
  return NewsRepository(
    sources: [
      EastmoneyKuaixunSource(marketDio),
      EastmoneyStockNewsSource(marketDio),
      SinaFinanceRollSource(marketDio),
      GoogleNewsRssSource(dio),
      YahooFinanceRssSource(dio),
      BbcBusinessRssSource(dio),
    ],
  );
});
