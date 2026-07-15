import 'package:flutter/material.dart';

import '../../about/page/about_page.dart';
import '../../ai_chat/page/ai_chat_page.dart';
import '../../daily_review/page/daily_review_page.dart';
import '../../debug_log/page/debug_log_page.dart';
import '../../settings/page/settings_page.dart';
import '../../watchlist/page/watchlist_page.dart';
import '../widget/main_drawer.dart';

/// 应用主壳：侧边栏 + 自选列表
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  void _push(Widget page) {
    Navigator.of(context).pop();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: MainDrawer(
        onDailyReview: () => _push(const DailyReviewPage()),
        onAiChat: () => _push(const AiChatPage()),
        onSettings: () => _push(const SettingsPage()),
        onDebugLog: () => _push(const DebugLogPage()),
        onAbout: () => _push(const AboutPage()),
      ),
      body: WatchlistPage(onOpenDrawer: _openDrawer),
    );
  }
}
