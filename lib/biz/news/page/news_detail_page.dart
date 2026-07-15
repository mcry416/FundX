import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/widget/status_illustration.dart';
import '../../../data/news/models/news_item.dart';

/// App 内新闻详情（WebView 展示原文）
class NewsDetailPage extends StatefulWidget {
  const NewsDetailPage({super.key, required this.item});

  final NewsItem item;

  @override
  State<NewsDetailPage> createState() => _NewsDetailPageState();
}

class _NewsDetailPageState extends State<NewsDetailPage> {
  late final WebViewController _controller;
  var _progress = 0;
  var _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final uri = Uri.tryParse(widget.item.url);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (!mounted) return;
            setState(() => _progress = p);
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _progress = 100;
            });
          },
          onWebResourceError: (err) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = err.description;
            });
          },
        ),
      );

    if (uri != null) {
      _controller.loadRequest(uri);
    } else {
      _error = '无效链接';
      _loading = false;
    }
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.item.url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.item.source,
              style: AppTextStyles.title(fontSize: 15),
            ),
            Text(
              widget.item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption(color: muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: '浏览器打开',
            onPressed: _openExternal,
            icon: const Icon(Icons.open_in_browser),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading || (_progress > 0 && _progress < 100))
            LinearProgressIndicator(value: _progress / 100),
          Expanded(
            child: _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const StatusIllustration(
                            kind: StatusIllustrationKind.error,
                            width: 140,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '页面加载失败\n$_error',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body(),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                _error = null;
                                _loading = true;
                              });
                              _controller.reload();
                            },
                            child: const Text('重试'),
                          ),
                          TextButton(
                            onPressed: _openExternal,
                            child: const Text('用浏览器打开'),
                          ),
                        ],
                      ),
                    ),
                  )
                : WebViewWidget(controller: _controller),
          ),
        ],
      ),
    );
  }
}
