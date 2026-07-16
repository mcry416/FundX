import 'package:flutter/material.dart';

import '../../../common/widget/status_illustration.dart';

class WatchlistEmpty extends StatelessWidget {
  const WatchlistEmpty({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StatusIllustration(kind: StatusIllustrationKind.empty),
            const SizedBox(height: 16),
            const Text(
              '搜索名称或输入代码，查看实时估值与净值走势',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('添加基金'),
            ),
          ],
        ),
      ),
    );
  }
}
