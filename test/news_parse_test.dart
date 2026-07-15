import 'package:flutter_test/flutter_test.dart';
import 'package:fund_x/data/news/core/news_parse.dart';

void main() {
  test('fromRss parses items', () {
    const xml = '''
<?xml version="1.0"?>
<rss version="2.0"><channel>
<item><title>Hello ETF</title><link>https://example.com/a</link><description>desc</description></item>
<item><title>Second</title><link>https://example.com/b</link></item>
</channel></rss>
''';
    final items = NewsParse.fromRss(xmlText: xml, source: 'Test', language: 'en');
    expect(items.length, 2);
    expect(items.first.title, 'Hello ETF');
    expect(items.first.url, 'https://example.com/a');
    expect(items.first.language, 'en');
  });

  test('dedupeAndSort removes same title', () {
    final a = NewsParse.fromRss(
      xmlText:
          '<?xml version="1.0"?><rss><channel><item><title>Same</title><link>https://a</link></item></channel></rss>',
      source: 'A',
    );
    final b = NewsParse.fromRss(
      xmlText:
          '<?xml version="1.0"?><rss><channel><item><title>Same</title><link>https://b</link></item></channel></rss>',
      source: 'B',
    );
    final merged = NewsParse.dedupeAndSort([...a, ...b]);
    expect(merged.length, 1);
  });
}
