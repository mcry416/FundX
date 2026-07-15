import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository/fund_repository.dart';
import 'repository/market_index_repository.dart';
import 'source/eastmoney/eastmoney_client.dart';
import 'source/eastmoney/eastmoney_fund_source.dart';
import 'source/fundgz/fundgz_client.dart';
import 'source/fundgz/fundgz_valuation_source.dart';
import 'source/sina/sina_client.dart';
import 'source/sina/sina_fund_source.dart';
import 'source/tencent/tencent_index_client.dart';

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36',
        'Referer': 'https://fund.eastmoney.com/',
      },
    ),
  );
});

final fundgzClientProvider = Provider<FundgzClient>((ref) {
  return FundgzClient(ref.watch(dioProvider));
});

final sinaClientProvider = Provider<SinaClient>((ref) {
  return SinaClient(ref.watch(dioProvider));
});

final eastmoneyClientProvider = Provider<EastmoneyClient>((ref) {
  return EastmoneyClient(ref.watch(dioProvider));
});

final fundgzValuationSourceProvider = Provider<FundgzValuationSource>((ref) {
  return FundgzValuationSource(ref.watch(fundgzClientProvider));
});

final eastmoneyFundSourceProvider = Provider<EastmoneyFundSource>((ref) {
  return EastmoneyFundSource(ref.watch(eastmoneyClientProvider));
});

final sinaFundSourceProvider = Provider<SinaFundSource>((ref) {
  return SinaFundSource(
    ref.watch(sinaClientProvider),
    nameEnricher: ref.watch(eastmoneyFundSourceProvider),
  );
});

final fundRepositoryProvider = Provider<FundRepository>((ref) {
  return FundRepository(
    fundgz: ref.watch(fundgzValuationSourceProvider),
    sina: ref.watch(sinaFundSourceProvider),
    eastmoney: ref.watch(eastmoneyFundSourceProvider),
  );
});

/// 兼容旧命名
final fundApiProvider = fundRepositoryProvider;

final tencentIndexClientProvider = Provider<TencentIndexClient>((ref) {
  return TencentIndexClient(ref.watch(dioProvider));
});

final marketIndexRepositoryProvider = Provider<MarketIndexRepository>((ref) {
  return MarketIndexRepository(ref.watch(tencentIndexClientProvider));
});
