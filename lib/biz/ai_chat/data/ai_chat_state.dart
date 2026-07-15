enum AiChatRole { user, assistant, system }

/// 消息展示形态（与 API role 正交）
enum AiMessageKind {
  /// 普通文本 / Markdown
  text,

  /// 用户持仓快照卡片
  portfolio,

  /// AI 结构化建议回答（可带快捷追问）
  advice,
}

class PortfolioItemSnapshot {
  const PortfolioItemSnapshot({
    required this.code,
    required this.name,
    required this.positionAmount,
    required this.changePercent,
    required this.pnl,
  });

  final String code;
  final String name;
  final double positionAmount;
  final double changePercent;
  final double pnl;

  bool get isUp => pnl >= 0;
}

class AiChatMessage {
  AiChatMessage({
    required this.role,
    required this.kind,
    required this.content,
    this.streaming = false,
    this.portfolioItems,
    this.adviceActions,
    this.highlightCode,
  });

  final AiChatRole role;
  final AiMessageKind kind;

  /// 展示文案 / Markdown；portfolio 时作摘要；assistant/advice 为正文
  String content;
  bool streaming;

  /// kind == portfolio
  final List<PortfolioItemSnapshot>? portfolioItems;

  /// kind == advice：底部快捷追问
  final List<String>? adviceActions;

  /// 可选：建议气泡关联的主基金代码（跳转/强调用）
  final String? highlightCode;

  bool get includeInApi => content.trim().isNotEmpty;

  Map<String, String> toApiJson() => {
        'role': switch (role) {
          AiChatRole.user => 'user',
          AiChatRole.assistant => 'assistant',
          AiChatRole.system => 'system',
        },
        'content': content,
      };

  AiChatMessage copyWith({
    AiChatRole? role,
    AiMessageKind? kind,
    String? content,
    bool? streaming,
    List<PortfolioItemSnapshot>? portfolioItems,
    List<String>? adviceActions,
    String? highlightCode,
  }) {
    return AiChatMessage(
      role: role ?? this.role,
      kind: kind ?? this.kind,
      content: content ?? this.content,
      streaming: streaming ?? this.streaming,
      portfolioItems: portfolioItems ?? this.portfolioItems,
      adviceActions: adviceActions ?? this.adviceActions,
      highlightCode: highlightCode ?? this.highlightCode,
    );
  }
}

class AiChatState {
  const AiChatState({
    required this.messages,
    required this.streaming,
    this.error,
    this.bootstrapped = false,
  });

  factory AiChatState.initial() => const AiChatState(
        messages: [],
        streaming: false,
      );

  final List<AiChatMessage> messages;
  final bool streaming;
  final String? error;
  final bool bootstrapped;

  AiChatState copyWith({
    List<AiChatMessage>? messages,
    bool? streaming,
    String? error,
    bool clearError = false,
    bool? bootstrapped,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      streaming: streaming ?? this.streaming,
      error: clearError ? null : (error ?? this.error),
      bootstrapped: bootstrapped ?? this.bootstrapped,
    );
  }
}

/// 开场分析用的持仓上下文
class PortfolioOpening {
  const PortfolioOpening({
    required this.items,
    required this.apiUserPrompt,
    required this.bestCode,
    required this.worstCode,
  });

  final List<PortfolioItemSnapshot> items;
  final String apiUserPrompt;
  final String bestCode;
  final String worstCode;
}
