import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../biz/watchlist/page/watchlist_page.dart';
import 'theme/app_theme.dart';
import 'theme/market_region_provider.dart';

class FundXApp extends ConsumerWidget {
  const FundXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final region = ref.watch(marketRegionProvider);
    return MaterialApp(
      title: 'Fund X',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(region: region),
      darkTheme: AppTheme.dark(region: region),
      home: const WatchlistPage(),
    );
  }
}
