import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../prefs/app_prefs_service.dart';
import '../prefs/deepseek_api_key_provider.dart';
import 'app_skin.dart';

final appSkinProvider = NotifierProvider<AppSkinNotifier, AppSkin>(
  AppSkinNotifier.new,
);

class AppSkinNotifier extends Notifier<AppSkin> {
  @override
  AppSkin build() {
    Future.microtask(_hydrate);
    return AppSkin.classic;
  }

  AppPrefsService get _prefs => ref.read(appPrefsServiceProvider);

  Future<void> _hydrate() async {
    try {
      final id = await _prefs.loadAppSkin();
      final skin = AppSkin.fromId(id);
      if (state != skin) state = skin;
    } catch (_) {
      // 保持默认经典
    }
  }

  Future<void> setSkin(AppSkin skin) async {
    if (state == skin) return;
    state = skin;
    try {
      await _prefs.saveAppSkin(skin.id);
    } catch (_) {
      // 内存态已切换，持久化失败不回滚
    }
  }
}
