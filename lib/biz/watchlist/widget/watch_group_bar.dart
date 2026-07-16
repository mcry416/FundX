import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';

/// 自选顶部分组切换条：全部 / 各分组 / 新建
class WatchGroupBar extends StatelessWidget {
  const WatchGroupBar({
    super.key,
    required this.groups,
    required this.selectedGroupId,
    required this.onSelect,
    required this.onAdd,
    required this.onRename,
    required this.onDelete,
  });

  final List<WatchGroup> groups;
  final String selectedGroupId;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<WatchGroup> onRename;
  final ValueChanged<WatchGroup> onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _chip(
            context,
            label: '全部',
            selected: selectedGroupId == WatchGroup.allId,
            onTap: () => onSelect(WatchGroup.allId),
          ),
          const SizedBox(width: 8),
          for (final g in groups) ...[
            GestureDetector(
              onLongPress: () => _showGroupMenu(context, g),
              child: _chip(
                context,
                label: g.name,
                selected: selectedGroupId == g.id,
                onTap: () => onSelect(g.id),
              ),
            ),
            const SizedBox(width: 8),
          ],
          ActionChip(
            avatar: const Icon(Icons.add, size: 16),
            label: Text('新建', style: AppTextStyles.caption(fontSize: 13)),
            onPressed: onAdd,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: AppTextStyles.caption(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected
            ? Theme.of(context).colorScheme.onPrimary
            : Theme.of(context).colorScheme.onSurface,
      ),
      selectedColor: Theme.of(context).colorScheme.primary,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }

  Future<void> _showGroupMenu(BuildContext context, WatchGroup group) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(group.name, style: AppTextStyles.title()),
                subtitle: const Text('长按分组 · 分组操作'),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('重命名'),
                onTap: () => Navigator.pop(ctx, 'rename'),
              ),
              if (!group.isDefault)
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.red.shade400),
                  title: Text(
                    '删除分组',
                    style: TextStyle(color: Colors.red.shade400),
                  ),
                  subtitle: const Text('组内基金将移回「默认」'),
                  onTap: () => Navigator.pop(ctx, 'delete'),
                ),
            ],
          ),
        );
      },
    );
    if (action == 'rename') onRename(group);
    if (action == 'delete') onDelete(group);
  }
}
