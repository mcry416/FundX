import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../biz/main/page/main_page.dart';
import 'theme/app_skin_provider.dart';
import 'theme/app_theme.dart';
import 'theme/market_region_provider.dart';

class FundXApp extends ConsumerWidget {
  const FundXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final region = ref.watch(marketRegionProvider);
    final skin = ref.watch(appSkinProvider);

    return MaterialApp(
      title: 'Fund X',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.of(
        skin: skin,
        brightness: Brightness.light,
        region: region,
      ),
      darkTheme: AppTheme.of(
        skin: skin,
        brightness: Brightness.dark,
        region: region,
      ),
      themeMode: skin.forceDark ? ThemeMode.dark : ThemeMode.system,
      home: const MainPage(),
    );
  }
}
