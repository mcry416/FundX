import 'package:flutter/material.dart';

import '../../../common/models/fund_models.dart';
import '../util/fund_detail_util.dart';

class FundMetricRow extends StatelessWidget {
  const FundMetricRow({super.key, required this.valuation});

  final FundValuation valuation;

  @override
  Widget build(BuildContext context) {
    final accent = FundDetailUtil.trendColor(valuation.isUp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: _Metric(
                  label: '估算净值',
                  value: FundDetailUtil.formatNav(valuation.estimatedNav),
                  color: accent,
                ),
              ),
              Expanded(
                child: _Metric(
                  label: '估算涨跌',
                  value: FundDetailUtil.formatChangePercent(
                    valuation.estimatedChangePercent,
                  ),
                  color: accent,
                ),
              ),
              Expanded(
                child: _Metric(
                  label: '单位净值',
                  value: FundDetailUtil.formatNav(valuation.nav),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            FundDetailUtil.metaLine(valuation),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
