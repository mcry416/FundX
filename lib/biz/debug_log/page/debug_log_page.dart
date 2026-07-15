import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/util/fund_log.dart';
import '../../../common/widget/status_illustration.dart';

class DebugLogPage extends StatefulWidget {
  const DebugLogPage({super.key});

  @override
  State<DebugLogPage> createState() => _DebugLogPageState();
}

class _DebugLogPageState extends State<DebugLogPage> {
  /// null = 全部；否则只看该等级
  FundLogLevel? _level;

  static final _timeFmt = DateFormat('HH:mm:ss.SSS');

  List<FundLogEntry> _visible(List<FundLogEntry> all) {
    final filtered =
        _level == null ? all : all.where((e) => e.level == _level);
    return filtered.toList(growable: false).reversed.toList(growable: false);
  }

  Future<void> _copyAll(List<FundLogEntry> entries) async {
    if (entries.isEmpty) return;
    final buf = StringBuffer();
    for (final e in entries.reversed) {
      buf.writeln(
        '${_timeFmt.format(e.time)} [${e.level.short}] [${e.tag}] ${e.message}',
      );
      if (e.detail != null) buf.writeln(e.detail);
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制到剪贴板')),
    );
  }

  Color _levelColor(BuildContext context, FundLogLevel level) {
    final scheme = Theme.of(context).colorScheme;
    return switch (level) {
      FundLogLevel.debug => scheme.onSurfaceVariant,
      FundLogLevel.info => scheme.primary,
      FundLogLevel.warn => Colors.orange.shade800,
      FundLogLevel.error => scheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(
        title: Text('调试日志', style: AppTextStyles.title()),
        actions: [
          IconButton(
            tooltip: '复制',
            onPressed: () {
              final list = _visible(FundLog.entries);
              _copyAll(list);
            },
            icon: const Icon(Icons.copy_outlined),
          ),
          IconButton(
            tooltip: '清空',
            onPressed: () {
              FundLog.clear();
              setState(() {});
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('全部'),
                  selected: _level == null,
                  onSelected: (_) => setState(() => _level = null),
                ),
                const SizedBox(width: 8),
                for (final level in FundLogLevel.values) ...[
                  FilterChip(
                    label: Text(level.label),
                    selected: _level == level,
                    onSelected: (_) => setState(() => _level = level),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ValueListenableBuilder<int>(
                valueListenable: FundLog.revision,
                builder: (_, _, _) {
                  final n = _visible(FundLog.entries).length;
                  final hint = _level == null
                      ? '共 ${FundLog.entries.length} 条'
                      : '${_level!.label} · $n 条';
                  return Text(hint, style: AppTextStyles.caption(color: muted));
                },
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: FundLog.revision,
              builder: (context, _, _) {
                final items = _visible(FundLog.entries);
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const StatusIllustration(
                          kind: StatusIllustrationKind.empty,
                          width: 140,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '暂无日志',
                          style: AppTextStyles.caption(color: muted),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final e = items[index];
                    final color = _levelColor(context, e.level);
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  e.level.short,
                                  style: AppTextStyles.code(
                                    fontSize: 11,
                                    color: color,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _timeFmt.format(e.time),
                                style: AppTextStyles.number(
                                  fontSize: 11,
                                  color: muted,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                e.tag,
                                style: AppTextStyles.caption(color: muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SelectableText(
                            e.message,
                            style: AppTextStyles.number(fontSize: 13),
                          ),
                          if (e.detail != null) ...[
                            const SizedBox(height: 4),
                            SelectableText(
                              e.detail!,
                              style: AppTextStyles.number(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
