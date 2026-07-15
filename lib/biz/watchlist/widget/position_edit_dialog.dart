import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_text_styles.dart';
import '../util/watchlist_util.dart';

enum PositionEditAction { saved, cleared }

class PositionEditResult {
  const PositionEditResult._({
    required this.action,
    this.positionAmount,
    this.costAmount,
  });

  const PositionEditResult.saved({
    required double positionAmount,
    double? costAmount,
  }) : this._(
          action: PositionEditAction.saved,
          positionAmount: positionAmount,
          costAmount: costAmount,
        );

  const PositionEditResult.cleared()
      : this._(action: PositionEditAction.cleared);

  final PositionEditAction action;
  final double? positionAmount;
  final double? costAmount;
}

/// 编辑持仓市值与成本；清空表示不设持仓
Future<PositionEditResult?> showPositionEditDialog({
  required BuildContext context,
  required String fundName,
  double? initialPositionAmount,
  double? initialCostAmount,
}) {
  return showDialog<PositionEditResult>(
    context: context,
    builder: (ctx) => _PositionEditDialog(
      fundName: fundName,
      initialPositionAmount: initialPositionAmount,
      initialCostAmount: initialCostAmount,
    ),
  );
}

class _PositionEditDialog extends StatefulWidget {
  const _PositionEditDialog({
    required this.fundName,
    required this.initialPositionAmount,
    required this.initialCostAmount,
  });

  final String fundName;
  final double? initialPositionAmount;
  final double? initialCostAmount;

  @override
  State<_PositionEditDialog> createState() => _PositionEditDialogState();
}

class _PositionEditDialogState extends State<_PositionEditDialog> {
  late final TextEditingController _positionController;
  late final TextEditingController _costController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _positionController = TextEditingController(
      text: widget.initialPositionAmount == null
          ? ''
          : WatchlistUtil.formatAmount(widget.initialPositionAmount!),
    );
    _costController = TextEditingController(
      text: widget.initialCostAmount == null
          ? ''
          : WatchlistUtil.formatAmount(widget.initialCostAmount!),
    );
  }

  @override
  void dispose() {
    _positionController.dispose();
    _costController.dispose();
    super.dispose();
  }

  void _submit({required bool clear}) {
    if (clear) {
      Navigator.pop(context, const PositionEditResult.cleared());
      return;
    }
    final posRaw = _positionController.text.trim().replaceAll(',', '');
    if (posRaw.isEmpty) {
      setState(() => _error = '请输入持仓金额，或点「清除持仓」');
      return;
    }
    final position = double.tryParse(posRaw);
    if (position == null || position <= 0) {
      setState(() => _error = '请输入有效的持仓金额');
      return;
    }
    final costRaw = _costController.text.trim().replaceAll(',', '');
    double? cost;
    if (costRaw.isNotEmpty) {
      cost = double.tryParse(costRaw);
      if (cost == null || cost <= 0) {
        setState(() => _error = '成本金额无效，可留空');
        return;
      }
    }
    Navigator.pop(
      context,
      PositionEditResult.saved(positionAmount: position, costAmount: cost),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('持仓与成本'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.fundName,
              style: AppTextStyles.caption(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _positionController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: '持仓金额 / 当前市值（元）',
                hintText: '例如 10000',
                prefixText: '¥ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _costController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: '成本金额（可选）',
                hintText: '投入本金，用于总收益',
                prefixText: '¥ ',
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(clear: false),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _submit(clear: true),
          child: const Text('清除持仓'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => _submit(clear: false),
          child: const Text('保存'),
        ),
      ],
    );
  }
}
