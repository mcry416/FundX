import 'package:xml/xml.dart';

import '../../core/fund_parse.dart';
import '../models/news_item.dart';

class NewsParse {
  NewsParse._();

  static List<NewsItem> fromRss({
    required String xmlText,
    required String source,
    String? language,
    int limit = 30,
  }) {
    final doc = XmlDocument.parse(xmlText);
    final items = <NewsItem>[];
    for (final node in doc.findAllElements('item')) {
      final title = node.getElement('title')?.innerText.trim() ?? '';
      final link = node.getElement('link')?.innerText.trim() ?? '';
      final desc = node.getElement('description')?.innerText;
      final pub = node.getElement('pubDate')?.innerText;
      if (title.isEmpty || link.isEmpty) continue;
      items.add(
        NewsItem(
          id: '${source}_${link.hashCode}_${title.hashCode}',
          title: FundParse.stripHtml(title),
          url: link,
          source: source,
          summary: desc == null ? null : FundParse.stripHtml(desc),
          publishedAt: _parseRssDate(pub),
          language: language,
        ),
      );
      if (items.length >= limit) break;
    }
    return items;
  }

  static DateTime? _parseRssDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      // RFC822 常见格式，粗解析
      return null;
    }
  }

  static String? eastmoneyMarketSymbol(String code, String? market) {
    final c = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(c)) return null;
    final m = market?.trim();
    if (m == '1' || c.startsWith('6') || c.startsWith('9')) return 'SH$c';
    return 'SZ$c';
  }

  static List<NewsItem> dedupeAndSort(List<NewsItem> items) {
    final seen = <String>{};
    final out = <NewsItem>[];
    for (final n in items) {
      final key = n.title.trim().toLowerCase();
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      out.add(n);
    }
    out.sort((a, b) {
      final at = a.publishedAt;
      final bt = b.publishedAt;
      if (at == null && bt == null) return 0;
      if (at == null) return 1;
      if (bt == null) return -1;
      return bt.compareTo(at);
    });
    return out;
  }
}
