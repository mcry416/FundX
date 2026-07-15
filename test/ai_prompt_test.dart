import 'package:flutter_test/flutter_test.dart';
import 'package:fund_x/biz/ai_chat/service/ai_prompt.dart';
import 'package:fund_x/common/models/fund_models.dart';

void main() {
  test('buildOpening picks best and worst pnl', () {
    final funds = [
      const WatchFund(code: '000001', name: '涨得好', positionAmount: 10000),
      const WatchFund(code: '000002', name: '跌得惨', positionAmount: 10000),
    ];
    final valuations = {
      '000001': const FundValuation(
        code: '000001',
        name: '涨得好',
        navDate: '',
        nav: 1,
        estimatedNav: 1.02,
        estimatedChangePercent: 2,
        estimateTime: '',
      ),
      '000002': const FundValuation(
        code: '000002',
        name: '跌得惨',
        navDate: '',
        nav: 1,
        estimatedNav: 0.97,
        estimatedChangePercent: -3,
        estimateTime: '',
      ),
    };
    final opening = AiPrompt.buildOpening(funds: funds, valuations: valuations);
    expect(opening, isNotNull);
    expect(opening!.bestCode, '000001');
    expect(opening.worstCode, '000002');
    expect(opening.items.length, 2);
    expect(opening.apiUserPrompt, contains('涨得好'));
    expect(opening.apiUserPrompt, contains('跌得惨'));
  });

  test('buildOpening null without position', () {
    final opening = AiPrompt.buildOpening(
      funds: const [WatchFund(code: '000001', name: 'A')],
      valuations: const {},
    );
    expect(opening, isNull);
  });
}
