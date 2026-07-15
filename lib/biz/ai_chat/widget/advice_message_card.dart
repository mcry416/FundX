import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../app/theme/app_text_styles.dart';
import '../data/ai_chat_state.dart';

/// AI 建议回答：标识建议 + Markdown 流式正文 + 快捷追问
class AdviceMessageCard extends StatelessWidget {
  const AdviceMessageCard({
    super.key,
    required this.message,
    required this.onAction,
    this.busy = false,
  });

  final AiChatMessage message;
  final void Function(String prompt) onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final actions = message.adviceActions ?? const <String>[];

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.tertiaryContainer.withValues(alpha: 0.55),
              scheme.surfaceContainerHighest.withValues(alpha: 0.7),
            ],
          ),
          border: Border.all(color: scheme.tertiary.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 16, color: scheme.tertiary),
                const SizedBox(width: 6),
                Text('智者建议', style: AppTextStyles.title(fontSize: 14)),
                if (message.streaming) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: scheme.tertiary,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (message.content.isEmpty && message.streaming)
              Text('正在生成建议…', style: AppTextStyles.caption(color: muted))
            else
              MarkdownBody(
                data: message.content,
                selectable: true,
                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                  p: AppTextStyles.body(),
                  h1: AppTextStyles.title(fontSize: 18),
                  h2: AppTextStyles.title(fontSize: 16),
                  h3: AppTextStyles.title(fontSize: 15),
                  listBullet: AppTextStyles.body(),
                  code: AppTextStyles.code(fontSize: 12),
                ),
              ),
            if (!message.streaming && actions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('继续追问', style: AppTextStyles.caption(color: muted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in actions)
                    ActionChip(
                      label: Text(a, style: AppTextStyles.caption()),
                      onPressed: busy ? null : () => onAction(a),
                    ),
                ],
              ),
            ],
            if (!message.streaming && message.content.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '仅供讨论参考，不构成投资建议',
                style: AppTextStyles.caption(color: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
