import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/prefs/deepseek_api_key_provider.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../../watchlist/data/watchlist_notifier.dart';
import '../../watchlist/util/watchlist_util.dart';
import '../service/ai_prompt.dart';
import '../service/deepseek_client.dart';
import 'ai_chat_state.dart';

/// 进入智者咨金页时的可选上下文（如从基金详情带入）
class AiChatEntry {
  const AiChatEntry({this.focusFund, this.focusValuation});

  final WatchFund? focusFund;
  final FundValuation? focusValuation;

  @override
  bool operator ==(Object other) {
    return other is AiChatEntry &&
        other.focusFund?.code == focusFund?.code &&
        other.focusValuation?.estimatedChangePercent ==
            focusValuation?.estimatedChangePercent &&
        other.focusValuation?.estimatedNav == focusValuation?.estimatedNav;
  }

  @override
  int get hashCode => Object.hash(
        focusFund?.code,
        focusValuation?.estimatedChangePercent,
        focusValuation?.estimatedNav,
      );
}

final deepseekDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 5),
    ),
  );
});

final deepseekClientProvider = Provider<DeepseekClient>((ref) {
  return DeepseekClient(ref.watch(deepseekDioProvider));
});

final aiChatProvider = NotifierProvider.autoDispose
    .family<AiChatNotifier, AiChatState, AiChatEntry>(AiChatNotifier.new);

class AiChatNotifier extends Notifier<AiChatState> {
  AiChatNotifier(this.entry);

  final AiChatEntry entry;

  CancelToken? _cancel;
  PortfolioOpening? _lastOpening;

  DeepseekClient get _client => ref.read(deepseekClientProvider);

  @override
  AiChatState build() {
    ref.onDispose(() {
      _cancel?.cancel('disposed');
    });
    Future.microtask(bootstrap);
    return AiChatState.initial();
  }

  Future<void> bootstrap() async {
    if (state.bootstrapped) return;

    final key = await ref.read(appPrefsServiceProvider).loadDeepseekApiKey();
    final watch = ref.read(watchlistProvider);
    final opening = AiPrompt.buildOpening(
      funds: watch.funds,
      valuations: watch.valuations,
    );
    _lastOpening = opening;

    if (key == null || key.isEmpty) {
      state = state.copyWith(
        messages: [
          if (opening != null) _portfolioMessage(opening),
          AiChatMessage(
            role: AiChatRole.assistant,
            kind: AiMessageKind.text,
            content: '尚未配置 DeepSeek API Key。请打开「设置」填写后再来对话。',
          ),
        ],
        bootstrapped: true,
      );
      return;
    }

    final focus = entry.focusFund;
    if (focus != null) {
      state = state.copyWith(
        messages: [
          if (opening != null) _portfolioMessage(opening),
        ],
        bootstrapped: true,
      );
      final valuation = entry.focusValuation ?? watch.valuationOf(focus.code);
      await askAboutFund(focus, valuation);
      return;
    }

    if (opening == null) {
      state = state.copyWith(
        messages: [
          AiChatMessage(
            role: AiChatRole.assistant,
            kind: AiMessageKind.text,
            content: AiPrompt.welcomeNoPosition,
          ),
        ],
        bootstrapped: true,
      );
      return;
    }

    state = state.copyWith(
      messages: [_portfolioMessage(opening)],
      bootstrapped: true,
    );
    await _streamReply(
      userApiContent: opening.apiUserPrompt,
      replyKind: AiMessageKind.advice,
      adviceActions: _actionsFor(opening),
      appendUserTextBubble: false,
    );
  }

  AiChatMessage _portfolioMessage(PortfolioOpening opening) {
    return AiChatMessage(
      role: AiChatRole.user,
      kind: AiMessageKind.portfolio,
      content: opening.apiUserPrompt,
      portfolioItems: opening.items,
    );
  }

  List<String> _actionsFor(PortfolioOpening opening) {
    final best = opening.items.firstWhere((e) => e.code == opening.bestCode);
    final worst = opening.items.firstWhere((e) => e.code == opening.worstCode);
    return AiPrompt.adviceActionsFor(
      bestCode: opening.bestCode,
      worstCode: opening.worstCode,
      bestName: best.name,
      worstName: worst.name,
    );
  }

  Future<void> analyzePortfolio() async {
    final opening = _lastOpening ??
        AiPrompt.buildOpening(
          funds: ref.read(watchlistProvider).funds,
          valuations: ref.read(watchlistProvider).valuations,
        );
    if (opening == null) {
      state = state.copyWith(error: '暂无持仓数据，请先在自选填写持仓金额');
      return;
    }
    _lastOpening = opening;
    await _streamReply(
      userApiContent: opening.apiUserPrompt,
      replyKind: AiMessageKind.advice,
      adviceActions: _actionsFor(opening),
      appendUserTextBubble: false,
      ensurePortfolioCard: true,
    );
  }

  Future<void> askAboutHolding(PortfolioItemSnapshot item) async {
    final prompt =
        '请专门分析我持仓的「${item.name}」（${item.code}）：'
        '持仓约 ${item.positionAmount.toStringAsFixed(2)} 元，'
        '今日估算涨跌 ${item.changePercent.toStringAsFixed(2)}%，'
        '估算盈亏 ${item.pnl.toStringAsFixed(2)} 元。'
        '说明可能原因、风险与观察点，不构成投资建议。';
    await sendUserMessage(
      prompt,
      replyKind: AiMessageKind.advice,
      adviceActions: [
        '这只基金适合什么市场环境？',
        '同类基金有什么对照角度？',
        '若继续持有要注意什么？',
      ],
    );
  }

  /// 从基金详情进入：可无持仓金额，也能追问该基金
  Future<void> askAboutFund(WatchFund fund, FundValuation? valuation) async {
    final change = valuation?.estimatedChangePercent;
    final pnl = WatchlistUtil.estimatedPnl(fund.positionAmount, change);
    final buf = StringBuffer()
      ..writeln('请分析基金「${fund.name}」（${fund.code}）。');
    if (valuation != null) {
      buf.writeln(
        '最新估算净值 ${WatchlistUtil.formatNav(valuation.estimatedNav)}，'
        '估算涨跌 ${WatchlistUtil.formatChangePercent(valuation.estimatedChangePercent)}'
        '${valuation.estimateTime.isEmpty ? '' : '，估值时间 ${valuation.estimateTime}'}。',
      );
    }
    if (fund.hasPosition && pnl != null) {
      buf.writeln(
        '我当前持仓约 ${WatchlistUtil.formatAmount(fund.positionAmount!)} 元，'
        '估算盈亏 ${WatchlistUtil.formatMoney(pnl)} 元。',
      );
    } else {
      buf.writeln('我尚未填写该基金持仓金额，请从基金本身与相关板块角度解读。');
    }
    buf.writeln('请说明今日/近期可能驱动因素、主要风险与观察点，不构成投资建议。');

    await sendUserMessage(
      buf.toString(),
      replyKind: AiMessageKind.advice,
      adviceActions: [
        '这只基金风格与持仓偏好？',
        '相关板块最近怎么看？',
        '有哪些风险需要盯着？',
      ],
    );
  }

  Future<void> sendUserMessage(
    String raw, {
    AiMessageKind replyKind = AiMessageKind.text,
    List<String>? adviceActions,
  }) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    await _streamReply(
      userApiContent: text,
      replyKind: replyKind,
      adviceActions: adviceActions ??
          (replyKind == AiMessageKind.advice
              ? AiPrompt.adviceActionsDefault
              : null),
      appendUserTextBubble: true,
    );
  }

  Future<void> sendQuickAction(String prompt) => sendUserMessage(
        prompt,
        replyKind: AiMessageKind.advice,
      );

  Future<void> _streamReply({
    required String userApiContent,
    required AiMessageKind replyKind,
    List<String>? adviceActions,
    required bool appendUserTextBubble,
    bool ensurePortfolioCard = false,
  }) async {
    if (state.streaming) {
      state = state.copyWith(error: '请等待回复完成');
      return;
    }

    final key = await ref.read(appPrefsServiceProvider).loadDeepseekApiKey();
    if (key == null || key.isEmpty) {
      state = state.copyWith(error: '请先在设置中配置 DeepSeek API Key');
      return;
    }

    final prior = [
      for (final m in state.messages)
        if (m.includeInApi) m,
    ];

    final next = [...state.messages];
    if (ensurePortfolioCard &&
        _lastOpening != null &&
        !next.any((m) => m.kind == AiMessageKind.portfolio)) {
      next.insert(0, _portfolioMessage(_lastOpening!));
    }

    if (appendUserTextBubble) {
      next.add(
        AiChatMessage(
          role: AiChatRole.user,
          kind: AiMessageKind.text,
          content: userApiContent,
        ),
      );
    }

    next.add(
      AiChatMessage(
        role: AiChatRole.assistant,
        kind: replyKind,
        content: '',
        streaming: true,
        adviceActions: adviceActions,
      ),
    );

    state = state.copyWith(messages: next, streaming: true, clearError: true);

    final forApi = <Map<String, String>>[
      {'role': 'system', 'content': AiPrompt.system},
      for (final m in prior) m.toApiJson(),
      {'role': 'user', 'content': userApiContent},
    ];

    _cancel = CancelToken();
    final buf = StringBuffer();
    try {
      await _client.streamChat(
        apiKey: key,
        messages: forApi,
        cancelToken: _cancel,
        onDelta: (delta) {
          buf.write(delta);
          final list = [...state.messages];
          list[list.length - 1] = list.last.copyWith(
            content: buf.toString(),
            streaming: true,
          );
          state = state.copyWith(messages: list);
        },
      );
      final list = [...state.messages];
      list[list.length - 1] = list.last.copyWith(
        content: buf.toString().isEmpty ? '（模型未返回内容）' : buf.toString(),
        streaming: false,
        adviceActions: adviceActions,
      );
      state = state.copyWith(messages: list, streaming: false);
      FundLog.i('ai chat turn ok chars=${buf.length} kind=${replyKind.name}');
    } catch (e, st) {
      FundLog.e('ai chat turn failed', error: e, stack: st);
      final list = [...state.messages];
      if (list.isNotEmpty && list.last.role == AiChatRole.assistant) {
        final partial = buf.toString();
        list[list.length - 1] = list.last.copyWith(
          content: partial.isEmpty ? '请求失败：$e' : '$partial\n\n—\n请求中断：$e',
          streaming: false,
        );
      }
      state = state.copyWith(
        messages: list,
        streaming: false,
        error: e.toString(),
      );
    } finally {
      _cancel = null;
    }
  }

  void stop() {
    _cancel?.cancel('user_stop');
    _cancel = null;
    if (!state.streaming) return;
    final list = [...state.messages];
    if (list.isNotEmpty && list.last.streaming) {
      list[list.length - 1] = list.last.copyWith(
        content: list.last.content.isEmpty ? '（已停止）' : list.last.content,
        streaming: false,
      );
    }
    state = state.copyWith(messages: list, streaming: false);
  }
}
