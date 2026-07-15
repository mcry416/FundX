import 'package:flutter_test/flutter_test.dart';
import 'package:fund_x/data/source/tencent/tencent_index_keys.dart';
import 'package:fund_x/data/source/tencent/tencent_index_mapper.dart';

void main() {
  test('parseIndexRaw 上证指数字段', () {
    const raw =
        '1~上证指数~000001~3955.58~3967.13~3963.73~576209492~0~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~~20260715161102~-11.55~-0.29~3981.67~3943.70~';
    final parsed = TencentIndexMapper.parseIndexRaw(raw)!;
    expect(parsed.price, closeTo(3955.58, 0.001));
    expect(parsed.change, closeTo(-11.55, 0.001));
    expect(parsed.changePercent, closeTo(-0.29, 0.001));
  });

  test('parseGlobalIndexRaw 日经225', () {
    const raw = 'N225~日经225指数~2026-07-15 14:30:01~68751.44~1007.94~1.49~AP~';
    final parsed = TencentIndexMapper.parseGlobalIndexRaw(raw)!;
    expect(parsed.price, closeTo(68751.44, 0.001));
    expect(parsed.change, closeTo(1007.94, 0.001));
    expect(parsed.changePercent, closeTo(1.49, 0.001));
  });

  test('parseResponse 多行脚本变量', () {
    const body = '''
v_sh000001="1~上证指数~000001~3955.58~3967.13~3963.73~576209492~0~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~0.00~0~~20260715161102~-11.55~-0.29~3981.67~3943.70~";
v_gzN225="N225~日经225指数~2026-07-15 14:30:01~68751.44~1007.94~1.49~AP~";
''';
    final list = TencentIndexMapper.parseResponse(
      body,
      keys: const [
        TencentIndexKey(code: 'sh000001', name: '上证指数'),
        TencentIndexKey(code: 'gzN225', name: '日经225'),
      ],
    );
    expect(list.length, 2);
    expect(list[0].name, '上证指数');
    expect(list[0].changePercent, closeTo(-0.29, 0.001));
    expect(list[1].name, '日经225');
    expect(list[1].price, closeTo(68751.44, 0.001));
  });
}
