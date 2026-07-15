import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/prefs/deepseek_api_key_provider.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/widget/status_illustration.dart';
import '../data/ai_chat_notifier.dart';
import '../data/ai_chat_state.dart';
import '../widget/advice_message_card.dart';
import '../widget/portfolio_message_card.dart';

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({
    super.key,
    this.focusFund,
    this.focusValuation,
  });

  /// 从基金详情进入时聚焦该基金
  final WatchFund? focusFund;
  final FundValuation? focusValuation;

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  late final AiChatEntry _entry = AiChatEntry(
    focusFund: widget.focusFund,
    focusValuation: widget.focusValuation,
  );

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _controller.text;
    _controller.clear();
    await ref.read(aiChatProvider(_entry).notifier).sendUserMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiChatProvider(_entry));
    final keyState = ref.watch(deepseekApiKeyProvider);
    final hasKey = (keyState.asData?.value ?? '').isNotEmpty;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final notifier = ref.read(aiChatProvider(_entry).notifier);

    ref.listen(aiChatProvider(_entry), (prev, next) {
      final prevLen = prev?.messages.lastOrNull?.content.length ?? 0;
      final nextLen = next.messages.lastOrNull?.content.length ?? 0;
      if (prev?.messages.length != next.messages.length ||
          (next.streaming && prevLen != nextLen)) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.focusFund == null
              ? '智者咨金'
              : '智者咨金 · ${widget.focusFund!.name}',
          style: AppTextStyles.title(),
        ),
        actions: [
          if (state.streaming)
            TextButton(
              onPressed: notifier.stop,
              child: const Text('停止'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (!hasKey)
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  '请先在设置中填写 DeepSeek API Key',
                  style: AppTextStyles.caption(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ),
          if (state.error != null)
            Material(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(state.error!, style: AppTextStyles.caption()),
              ),
            ),
          Expanded(
            child: state.messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const StatusIllustration(
                          kind: StatusIllustrationKind.done,
                          width: 140,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '正在准备…',
                          style: AppTextStyles.caption(color: muted),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    itemCount: state.messages.length,
                    itemBuilder: (context, index) {
                      final message = state.messages[index];
                      switch (message.kind) {
                        case AiMessageKind.portfolio:
                          return PortfolioMessageCard(
                            message: message,
                            busy: state.streaming,
                            onAskAbout: notifier.askAboutHolding,
                            onAnalyzeAll: notifier.analyzePortfolio,
                          );
                        case AiMessageKind.advice:
                          return AdviceMessageCard(
                            message: message,
                            busy: state.streaming,
                            onAction: notifier.sendQuickAction,
                          );
                        case AiMessageKind.text:
                          return _TextBubble(message: message);
                      }
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      enabled: hasKey && !state.streaming,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) {
                        if (hasKey && !state.streaming) _send();
                      },
                      decoration: InputDecoration(
                        hintText: '问基金 / 股票 / 板块 / 经济…',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: hasKey && !state.streaming ? _send : null,
                    icon: state.streaming
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextBubble extends StatelessWidget {
  const _TextBubble({required this.message});

  final AiChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == AiChatRole.user;
    final scheme = Theme.of(context).colorScheme;
    final bg = isUser
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest.withValues(alpha: 0.65);
    final align = isUser ? Alignment.centerRight : Alignment.centerLeft;

    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isUser ? '我' : '智者咨金',
              style: AppTextStyles.caption(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            if (isUser)
              SelectableText(message.content, style: AppTextStyles.body())
            else if (message.content.isEmpty && message.streaming)
              Text('思考中…', style: AppTextStyles.caption())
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
            if (message.streaming && message.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: scheme.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
