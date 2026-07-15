import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_text_styles.dart';
import '../util/watchlist_util.dart';

enum PositionEditAction { saved, cleared }

class PositionEditResult {
  const PositionEditResult._(this.action, this.amount);

  const PositionEditResult.saved(double amount)
      : this._(PositionEditAction.saved, amount);

  const PositionEditResult.cleared()
      : this._(PositionEditAction.cleared, null);

  final PositionEditAction action;
  final double? amount;
}

/// 编辑持仓金额（人民币），清空表示不设持仓
Future<PositionEditResult?> showPositionEditDialog({
  required BuildContext context,
  required String fundName,
  double? initialAmount,
}) {
  return showDialog<PositionEditResult>(
    context: context,
    builder: (ctx) => _PositionEditDialog(
      fundName: fundName,
      initialAmount: initialAmount,
    ),
  );
}

class _PositionEditDialog extends StatefulWidget {
  const _PositionEditDialog({
    required this.fundName,
    required this.initialAmount,
  });

  final String fundName;
  final double? initialAmount;

  @override
  State<_PositionEditDialog> createState() => _PositionEditDialogState();
}

class _PositionEditDialogState extends State<_PositionEditDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialAmount == null
          ? ''
          : WatchlistUtil.formatAmount(widget.initialAmount!),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit({required bool clear}) {
    if (clear) {
      Navigator.pop(context, const PositionEditResult.cleared());
      return;
    }
    final raw = _controller.text.trim().replaceAll(',', '');
    if (raw.isEmpty) {
      setState(() => _error = '请输入金额，或点「清除持仓」');
      return;
    }
    final value = double.tryParse(raw);
    if (value == null || value <= 0) {
      setState(() => _error = '请输入有效的正数金额');
      return;
    }
    Navigator.pop(context, PositionEditResult.saved(value));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('持仓金额'),
      content: Column(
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
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: InputDecoration(
              labelText: '金额（元）',
              hintText: '例如 10000',
              errorText: _error,
              prefixText: '¥ ',
            ),
            onSubmitted: (_) => _submit(clear: false),
          ),
        ],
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
