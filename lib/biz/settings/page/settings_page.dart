import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/prefs/deepseek_api_key_provider.dart';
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
    final keyAsync = ref.watch(deepseekApiKeyProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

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
    // 进入页时若 Key 已加载，补一次回填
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
        ],
      ),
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
