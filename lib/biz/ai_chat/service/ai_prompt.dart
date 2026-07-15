import '../../../biz/watchlist/util/watchlist_util.dart';
import '../../../common/models/fund_models.dart';
import '../data/ai_chat_state.dart';

class AiPrompt {
  AiPrompt._();

  static const system = '''
你是「智者咨金」，面向普通投资者的中文投顾问答助手。

【允许讨论范围】仅限：基金、股票、经济走势、板块/行业、金融市场与实时财经新闻、资产配置与持仓解读等投资相关话题。

【严禁】政治、军事、暴恐、违禁、色情、赌博、违法犯罪指导，以及与投资无关的闲聊引战。若用户偏离范围，请简短拒绝并引导回财经话题。

【表达要求】
- 使用简洁 Markdown（小标题、列表、加粗）。
- 明确声明：信息不构成投资建议，请独立判断与核查。
- 结合用户给出的持仓/估值数据解读时，区分「估算盈亏」与真实收益，勿夸大确定性。
- 当用户请求持仓分析时：先给结论摘要，再分点展开，最后给 1～3 条可执行的观察建议（非买卖指令）。
''';

  static const adviceActionsDefault = <String>[
    '展开讲讲盈利最好的那只基金',
    '展开讲讲亏损最大的那只基金',
    '结合当前持仓给风险提示',
  ];

  static List<String> adviceActionsFor({
    required String bestCode,
    required String worstCode,
    required String bestName,
    required String worstName,
  }) {
    if (bestCode == worstCode) {
      return [
        '为什么 $bestName 今天这样表现？',
        '这只基金要注意哪些风险？',
        '同类基金近期一般怎么看？',
      ];
    }
    return [
      '为什么 $bestName 盈利较好？',
      '为什么 $worstName 表现偏弱？',
      '两只持仓该如何平衡观察？',
    ];
  }

  /// 构造开场持仓卡片 + 发给模型的分析文案；无持仓返回 null
  static PortfolioOpening? buildOpening({
    required List<WatchFund> funds,
    required Map<String, FundValuation> valuations,
  }) {
    final rows = <PortfolioItemSnapshot>[];
    for (final f in funds) {
      final v = valuations[f.code];
      if (v == null) continue;
      final today = WatchlistUtil.todayRealtimePnl(
        f.positionAmount,
        v.estimatedChangePercent,
      );
      if (today == null || f.positionAmount == null) continue;
      rows.add(
        PortfolioItemSnapshot(
          code: f.code,
          name: f.name,
          positionAmount: f.positionAmount!,
          changePercent: v.estimatedChangePercent,
          pnl: today,
        ),
      );
    }
    if (rows.isEmpty) return null;

    rows.sort((a, b) => b.pnl.compareTo(a.pnl));
    final best = rows.first;
    final worst = rows.last;

    final buf = StringBuffer();
    buf.writeln('下面是我当前自选中的持仓表现，请做顾问式解读（不构成投资建议）：');
    buf.writeln();
    for (final r in rows) {
      final fund = funds.firstWhere((f) => f.code == r.code);
      final total = WatchlistUtil.totalPnl(fund.positionAmount, fund.costAmount);
      final costPart = fund.hasCost
          ? '，成本 ${WatchlistUtil.formatAmount(fund.costAmount!)} 元'
          : '';
      final totalPart = total == null
          ? ''
          : '，总收益 ${WatchlistUtil.formatMoney(total)} 元';
      buf.writeln(
        '- ${r.name}（${r.code}）：持仓 ${WatchlistUtil.formatAmount(r.positionAmount)} 元$costPart，'
        '估值涨跌 ${WatchlistUtil.formatChangePercent(r.changePercent)}，'
        '当日实时收益 ${WatchlistUtil.formatMoney(r.pnl)} 元$totalPart',
      );
    }
    buf.writeln();
    buf.writeln(
      '请重点解释：① 为什么「${best.name}」估算盈利较好；'
      '${best.code == worst.code ? '' : '② 为什么「${worst.name}」估算亏损较大 / 偏弱；'}'
      '并给出观察建议。',
    );

    return PortfolioOpening(
      items: rows,
      apiUserPrompt: buf.toString(),
      bestCode: best.code,
      worstCode: worst.code,
    );
  }

  static const welcomeNoPosition = '''
你好，我是**智者咨金**。

我可以帮你解读基金、股票、板块与宏观经济等话题。  
在自选中填写持仓金额并刷新估值后，我会展示你的持仓卡片，并给出结构化建议。

直接提问即可（请聚焦财经相关内容）。
''';
}
