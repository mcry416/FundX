import 'package:flutter/material.dart';
import 'package:fund_x/common/generated/assets.dart';
import 'package:fund_x/common/widget/common_image.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/widget/status_illustration.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: Text('关于', style: AppTextStyles.title())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        children: [
          CommonImage(
            Assets.images.fundxIcon128,
            width: 128,
            height: 128,
            fit: BoxFit.fitHeight,
          ),
          const SizedBox(height: 20),
          Text(
            'Fund X',
            textAlign: TextAlign.center,
            style: AppTextStyles.number(
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '版本 1.0.1',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(color: muted),
          ),
          const SizedBox(height: 24),
          Text(
            '基金实时估值与自选管理。数据来自公开行情源，仅供参考，不构成投资建议。\n作者：mcry416@outlook.com',
            textAlign: TextAlign.center,
            style: AppTextStyles.body(color: muted),
          ),
        ],
      ),
    );
  }
}
