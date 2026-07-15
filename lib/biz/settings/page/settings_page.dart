import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/prefs/deepseek_api_key_provider.dart';
import '../../../app/theme/app_skin.dart';
import '../../../app/theme/app_skin_provider.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/market_region_provider.dart';
import '../../../common/theme/market_colors.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _keyController = TextEditingController();
  var _obscure = true;
  var _hydrated = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(deepseekApiKeyProvider.notifier).save(_keyController.text);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('API Key 已保存')));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('保存失败: $e')));
    }
  }

  Future<void> _clearKey() async {
    _keyController.clear();
    await ref.read(deepseekApiKeyProvider.notifier).save(null);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已清除 API Key')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final region = ref.watch(marketRegionProvider);
    final skin = ref.watch(appSkinProvider);
    final keyAsync = ref.watch(deepseekApiKeyProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final scheme = Theme.of(context).colorScheme;

    ref.listen(deepseekApiKeyProvider, (prev, next) {
      next.whenData((value) {
        if (_hydrated) return;
        _hydrated = true;
        final text = value ?? '';
        if (_keyController.text != text) {
          _keyController.text = text;
        }
      });
    });
    if (!_hydrated && keyAsync.hasValue) {
      _hydrated = true;
      final text = keyAsync.asData?.value ?? '';
      if (_keyController.text != text) {
        _keyController.text = text;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('设置', style: AppTextStyles.title()),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              '皮肤',
              style: AppTextStyles.caption(color: muted),
            ),
          ),
          for (final s in AppSkin.values)
            _SkinTile(
              skin: s,
              selected: skin == s,
              onTap: () => ref.read(appSkinProvider.notifier).setSkin(s),
            ),
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '涨跌颜色',
              style: AppTextStyles.caption(color: muted),
            ),
          ),
          _RegionTile(
            title: 'A股习惯',
            subtitle: '红涨绿跌',
            selected: region == MarketRegion.mainlandChina,
            onTap: () => ref
                .read(marketRegionProvider.notifier)
                .setRegion(MarketRegion.mainlandChina),
          ),
          _RegionTile(
            title: '美股习惯',
            subtitle: '绿涨红跌',
            selected: region == MarketRegion.unitedStates,
            onTap: () => ref
                .read(marketRegionProvider.notifier)
                .setRegion(MarketRegion.unitedStates),
          ),
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'DeepSeek',
              style: AppTextStyles.caption(color: muted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _keyController,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'API Key',
                hintText: 'sk-…',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _obscure ? '显示' : '隐藏',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              '仅保存在本机数据库，用于「智者咨金」流式对话。',
              style: AppTextStyles.caption(color: muted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                FilledButton(
                  onPressed: keyAsync.isLoading ? null : _saveKey,
                  child: const Text('保存'),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: keyAsync.isLoading ? null : _clearKey,
                  child: const Text('清除'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Text(
              '当前皮肤：${skin.label}',
              style: AppTextStyles.caption(color: scheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkinTile extends StatelessWidget {
  const _SkinTile({
    required this.skin,
    required this.selected,
    required this.onTap,
  });

  final AppSkin skin;
  final bool selected;
  final VoidCallback onTap;

  List<Color> get _swatch => switch (skin) {
        AppSkin.classic => const [
            Color(0xFF1565C0),
            Color(0xFF90CAF9),
            Color(0xFFE3F2FD),
          ],
        AppSkin.tech => const [
            Color(0xFF00E5FF),
            Color(0xFF0B1220),
            Color(0xFF82B1FF),
          ],
        AppSkin.cyberpunk => const [
            Color(0xFFFF2A6D),
            Color(0xFF05D9E8),
            Color(0xFF0A0118),
          ],
      };

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListTile(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final c in _swatch)
            Container(
              width: 14,
              height: 28,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.08),
                ),
              ),
            ),
        ],
      ),
      title: Text(skin.label, style: AppTextStyles.title()),
      subtitle: Text(skin.subtitle, style: AppTextStyles.caption(color: muted)),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListTile(
      title: Text(title, style: AppTextStyles.title()),
      subtitle: Text(subtitle, style: AppTextStyles.caption(color: muted)),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }
}
