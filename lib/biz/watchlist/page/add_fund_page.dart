import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../data/providers.dart';
import '../util/watchlist_util.dart';

/// 添加基金二级页：名称 / 代码 / 拼音搜索后点选返回代码
class AddFundPage extends ConsumerStatefulWidget {
  const AddFundPage({super.key});

  @override
  ConsumerState<AddFundPage> createState() => _AddFundPageState();
}

class _AddFundPageState extends ConsumerState<AddFundPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  int _searchSeq = 0;

  List<FundSearchHit> _hits = const [];
  bool _searching = false;
  String? _error;
  String? _hint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onQueryChanged(String raw) {
    setState(() {
      _error = null;
      _hint = null;
    });
    _debounce?.cancel();
    final q = raw.trim();
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
        _searching = false;
      });
      return;
    }
    final isCode = RegExp(r'^\d+$').hasMatch(q);
    if (isCode && q.length < 3) {
      setState(() {
        _hits = const [];
        _searching = false;
      });
      return;
    }

    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 320), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    final seq = ++_searchSeq;
    try {
      final hits = await ref.read(fundRepositoryProvider).searchFunds(q);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _hits = hits;
        _searching = false;
        _hint = hits.isEmpty ? '未找到相关基金' : null;
      });
    } catch (_) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _hits = const [];
        _searching = false;
        _hint = '搜索失败，可直接输入 6 位代码添加';
      });
    }
  }

  void _pick(FundSearchHit hit) {
    Navigator.of(context).pop(hit.code);
  }

  void _submitCode() {
    final error = WatchlistUtil.validateFundCode(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(WatchlistUtil.normalizeCode(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(
        title: const Text('添加基金'),
        actions: [
          TextButton(
            onPressed: _submitCode,
            child: Text(
              '按代码添加',
              style: AppTextStyles.body(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: '名称 / 代码 / 拼音',
                hintText: '如 白酒、110022、YFD',
                errorText: _error,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : (_controller.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '清除',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _controller.clear();
                              _onQueryChanged('');
                            },
                          )),
                border: const OutlineInputBorder(),
              ),
              onChanged: _onQueryChanged,
              onSubmitted: (_) {
                if (_hits.isNotEmpty) {
                  _pick(_hits.first);
                } else {
                  _submitCode();
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '支持基金名称、6 位代码或拼音缩写；点选结果即可添加',
              style: AppTextStyles.caption(color: muted),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _buildResultArea(context, muted)),
        ],
      ),
    );
  }

  Widget _buildResultArea(BuildContext context, Color muted) {
    if (_hits.isEmpty) {
      return Center(
        child: Text(
          _hint ?? (_searching ? '搜索中…' : '输入关键词开始搜索'),
          style: AppTextStyles.caption(color: muted),
        ),
      );
    }

    return ListView.separated(
      itemCount: _hits.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
      itemBuilder: (context, index) {
        final hit = _hits[index];
        return ListTile(
          title: Text(
            hit.name,
            style: AppTextStyles.body(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [
              hit.code,
              if (hit.typeLabel.isNotEmpty) hit.typeLabel,
              if (hit.pinyin.isNotEmpty) hit.pinyin,
            ].join(' · '),
            style: AppTextStyles.caption(color: muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.add_circle_outline, size: 22),
          onTap: () => _pick(hit),
        );
      },
    );
  }
}
