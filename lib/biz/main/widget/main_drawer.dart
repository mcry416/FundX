import 'package:flutter/material.dart';
import 'package:fund_x/common/generated/assets.dart';
import 'package:fund_x/common/widget/common_image.dart';

import '../../../app/theme/app_text_styles.dart';

class MainDrawer extends StatelessWidget {
  const MainDrawer({
    super.key,
    required this.onDailyReview,
    required this.onSettings,
    required this.onAbout,
    required this.onDebugLog,
    required this.onAiChat,
  });

  final VoidCallback onDailyReview;
  final VoidCallback onSettings;
  final VoidCallback onAbout;
  final VoidCallback onDebugLog;
  final VoidCallback onAiChat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  CommonImage(
                    Assets.images.fundxIcon128,
                    width: 64,
                    fit: BoxFit.fitHeight,
                    borderRadius: BorderRadius.circular(32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fund X',
                          style: AppTextStyles.number(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '基金估值与自选',
                          style: AppTextStyles.caption(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.auto_graph),
              title: Text('今日回顾', style: AppTextStyles.title()),
              onTap: onDailyReview,
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: Text('AI-智者咨金', style: AppTextStyles.title()),
              onTap: onAiChat,
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text('设置', style: AppTextStyles.title()),
              onTap: onSettings,
            ),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: Text('调试日志', style: AppTextStyles.title()),
              onTap: onDebugLog,
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text('关于', style: AppTextStyles.title()),
              onTap: onAbout,
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'v1.0.0',
                style: AppTextStyles.caption(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
