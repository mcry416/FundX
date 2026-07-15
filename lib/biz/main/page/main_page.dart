import 'package:flutter/material.dart';

import '../../about/page/about_page.dart';
import '../../ai_chat/page/ai_chat_page.dart';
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

  void _openSettings() {
    Navigator.of(context).pop(); // close drawer
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsPage()),
    );
  }

  void _openAbout() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AboutPage()),
    );
  }

  void _openDebugLog() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DebugLogPage()),
    );
  }

  void _openAiChat() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AiChatPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: MainDrawer(
        onSettings: _openSettings,
        onAbout: _openAbout,
        onDebugLog: _openDebugLog,
        onAiChat: _openAiChat,
      ),
      body: WatchlistPage(onOpenDrawer: _openDrawer),
    );
  }
}
