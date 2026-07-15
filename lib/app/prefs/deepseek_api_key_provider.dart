import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_prefs_service.dart';

final appPrefsServiceProvider = Provider<AppPrefsService>((ref) {
  return AppPrefsService();
});

final deepseekApiKeyProvider =
    NotifierProvider<DeepseekApiKeyNotifier, AsyncValue<String?>>(
  DeepseekApiKeyNotifier.new,
);

class DeepseekApiKeyNotifier extends Notifier<AsyncValue<String?>> {
  @override
  AsyncValue<String?> build() {
    Future.microtask(_load);
    return const AsyncValue.loading();
  }

  AppPrefsService get _prefs => ref.read(appPrefsServiceProvider);

  Future<void> _load() async {
    try {
      final key = await _prefs.loadDeepseekApiKey();
      state = AsyncValue.data(key);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> save(String? key) async {
    state = const AsyncValue.loading();
    try {
      await _prefs.saveDeepseekApiKey(key);
      final saved = await _prefs.loadDeepseekApiKey();
      state = AsyncValue.data(saved);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  String? get valueOrNull => state.asData?.value;
}
