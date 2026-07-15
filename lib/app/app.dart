import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../biz/watchlist/page/watchlist_page.dart';
import 'theme/app_theme.dart';

class FundXApp extends ConsumerWidget {
  const FundXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Fund X',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const WatchlistPage(),
    );
  }
}
