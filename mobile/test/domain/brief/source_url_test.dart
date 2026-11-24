import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/source_url.dart';

void main() {
  group('sourceLabel', () {
    for (final (url, label) in [
      ('https://www.reddit.com/r/saas/comments/1', 'reddit.com'),
      ('https://news.ycombinator.com/item?id=1', 'news.ycombinator.com'),
      ('bozuk adres', 'kaynak'),
      ('https://www.şikayetvar.com/x', 'şikayetvar.com'),
      ('https://kullanici@ornek.com:8080/a', 'ornek.com'),
      ('HTTPS://WWW.Ornek.COM?x=1', 'ornek.com'),
      ('https://', 'kaynak'),
      ('javascript:alert(1)', 'kaynak'),
    ]) {
      test('$url → $label', () {
        expect(sourceLabel(url, fallback: 'kaynak'), label);
      });
    }
  });

  group('sourceHost', () {
    for (final (url, host) in [
      ('https://ornek.com#b', 'ornek.com'),
      ('https://u:p@ornek.com:80', 'ornek.com'),
      ('https:///yol', null),
      ('ornek.com/a', null),
    ]) {
      test('$url → $host', () => expect(sourceHost(url), host));
    }
  });

  group('isFullHttpUrl', () {
    for (final (url, ok) in [
      ('https://', false),
      ('https://ornek', false),
      ('https://ornek .com/a', false),
      ('ornek.com/a', false),
      ('javascript:alert(1)', false),
      ('data:text/html,x', false),
      ('ftp://ornek.com/a', false),
      ('https://ornek.com/a\n', false),
      ('http://[', false),
      ('http://sub.ornek.com.tr/yol?x=1#b', true),
      ('https://news.ycombinator.com/item?id=1', true),
      ('https://www.şikayetvar.com/x', true),
      ('HTTPS://ornek.com', true),
      // A10: web davranışı korunur (alan adında nokta yeter).
      ('https://a.', true),
    ]) {
      test('$url → $ok', () => expect(isFullHttpUrl(url), ok));
    }
  });
}
