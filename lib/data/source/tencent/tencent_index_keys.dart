/// 与 hzm0321/real-time-fund `MARKET_INDEX_KEYS` 对齐的可追踪指数
class TencentIndexKey {
  const TencentIndexKey({required this.code, required this.name});

  final String code;
  final String name;

  /// 全球指数（gz*）字段布局与 A 股/美股/港股不同
  bool get isGlobal => code.startsWith('gz');
}

/// 首页跑马灯默认展示集合（覆盖上证/深证/纳斯达克等）
const kBannerIndexKeys = <TencentIndexKey>[
  TencentIndexKey(code: 'sh000001', name: '上证指数'),
  TencentIndexKey(code: 'sz399001', name: '深证成指'),
  TencentIndexKey(code: 'sz399006', name: '创业板指'),
  TencentIndexKey(code: 'sh000300', name: '沪深300'),
  TencentIndexKey(code: 'sh000688', name: '科创50'),
  TencentIndexKey(code: 'usIXIC', name: '纳斯达克'),
  TencentIndexKey(code: 'usNDX', name: '纳斯达克100'),
  TencentIndexKey(code: 'usINX', name: '标普500'),
  TencentIndexKey(code: 'usDJI', name: '道琼斯'),
  TencentIndexKey(code: 'hkHSI', name: '恒生指数'),
  TencentIndexKey(code: 'hkHSTECH', name: '恒生科技'),
  TencentIndexKey(code: 'gzN225', name: '日经225'),
];

/// 开源项目完整列表（设置页扩展时可用）
const kAllMarketIndexKeys = <TencentIndexKey>[
  TencentIndexKey(code: 'sh000001', name: '上证指数'),
  TencentIndexKey(code: 'sh000016', name: '上证50'),
  TencentIndexKey(code: 'sz399001', name: '深证成指'),
  TencentIndexKey(code: 'sz399330', name: '深证100'),
  TencentIndexKey(code: 'bj899050', name: '北证50'),
  TencentIndexKey(code: 'sh000300', name: '沪深300'),
  TencentIndexKey(code: 'sz399006', name: '创业板指'),
  TencentIndexKey(code: 'sz399102', name: '创业板综'),
  TencentIndexKey(code: 'sz399673', name: '创业板50'),
  TencentIndexKey(code: 'sh000688', name: '科创50'),
  TencentIndexKey(code: 'sz399005', name: '中小100'),
  TencentIndexKey(code: 'sh000905', name: '中证500'),
  TencentIndexKey(code: 'sh000906', name: '中证800'),
  TencentIndexKey(code: 'sh000852', name: '中证1000'),
  TencentIndexKey(code: 'sh000903', name: '中证A100'),
  TencentIndexKey(code: 'sh000932', name: '500等权'),
  TencentIndexKey(code: 'sz399303', name: '国证2000'),
  TencentIndexKey(code: 'usIXIC', name: '纳斯达克'),
  TencentIndexKey(code: 'usNDX', name: '纳斯达克100'),
  TencentIndexKey(code: 'usINX', name: '标普500'),
  TencentIndexKey(code: 'usDJI', name: '道琼斯'),
  TencentIndexKey(code: 'hkHSI', name: '恒生指数'),
  TencentIndexKey(code: 'hkHSTECH', name: '恒生科技指数'),
  TencentIndexKey(code: 'gzFTSE', name: '富时100'),
  TencentIndexKey(code: 'gzFCHI', name: 'CAC40'),
  TencentIndexKey(code: 'gzGDAXI', name: '德国DAX'),
  TencentIndexKey(code: 'gzN225', name: '日经225'),
  TencentIndexKey(code: 'gzTPX', name: '东证指数'),
  TencentIndexKey(code: 'gzKS11', name: '韩国综合'),
  TencentIndexKey(code: 'gzKOSDAQ', name: '韩国创业板'),
];
