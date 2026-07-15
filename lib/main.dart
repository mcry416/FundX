import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/watchlist_controller.dart';
import 'utils/fund_log.dart';
import 'utils/network_probe.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FundLog.i('app starting');
  await NetworkProbe().run(reason: 'startup');
  final watchlist = WatchlistController();
  await watchlist.init();
  FundLog.i('app ready, runApp');
  runApp(FundXApp(watchlist: watchlist));
}

class FundXApp extends StatelessWidget {
  const FundXApp({super.key, required this.watchlist});

  final WatchlistController watchlist;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: watchlist,
      child: MaterialApp(
        title: 'Fund X',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1565C0),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF90CAF9),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
