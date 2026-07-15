import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/widget/status_illustration.dart';
import '../../../data/news/models/news_item.dart';
import '../page/news_detail_page.dart';

class FundNewsList extends StatelessWidget {
  const FundNewsList({
    super.key,
    required this.items,
    required this.loading,
    this.error,
    this.onRetry,
  });

  final List<NewsItem> items;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  static final _timeFmt = DateFormat('MM-dd HH:mm');

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (loading && items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (error != null && items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const StatusIllustration(
              kind: StatusIllustrationKind.error,
              width: 140,
            ),
            const SizedBox(height: 12),
            Text(error!, textAlign: TextAlign.center, style: AppTextStyles.caption()),
            const SizedBox(height: 12),
            if (onRetry != null)
              FilledButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const StatusIllustration(
              kind: StatusIllustrationKind.empty,
              width: 140,
            ),
            const SizedBox(height: 12),
            Text(
              '暂无相关新闻',
              style: AppTextStyles.caption(color: muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        if (loading) const LinearProgressIndicator(minHeight: 2),
        for (var i = 0; i < items.length; i++) ...[
          _NewsTile(item: items[i], timeFmt: _timeFmt),
          if (i != items.length - 1) const Divider(height: 1),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _NewsTile extends StatelessWidget {
  const _NewsTile({required this.item, required this.timeFmt});

  final NewsItem item;
  final DateFormat timeFmt;

  void _open(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewsDetailPage(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final time =
        item.publishedAt == null ? null : timeFmt.format(item.publishedAt!.toLocal());

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      title: Text(
        item.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.title(fontSize: 14),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Flexible(
              child: Text(
                item.source,
                style: AppTextStyles.caption(color: muted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (item.language != null) ...[
              Text(' · ', style: AppTextStyles.caption(color: muted)),
              Text(item.language!, style: AppTextStyles.caption(color: muted)),
            ],
            if (time != null) ...[
              Text(' · ', style: AppTextStyles.caption(color: muted)),
              Text(time, style: AppTextStyles.number(fontSize: 11, color: muted)),
            ],
          ],
        ),
      ),
      trailing: Icon(Icons.chevron_right, size: 18, color: muted),
      onTap: () => _open(context),
    );
  }
}
