import 'package:chatx/chatx.dart';
import 'package:chatx/src/link_preview/link_extractor.dart';
import 'package:chatx/src/link_preview/open_graph_parser.dart';
import 'package:flutter_test/flutter_test.dart';

final page = Uri.parse('https://example.com/articles/1?ref=x');

void main() {
  group('parseOpenGraph', () {
    test('reads Open Graph tags in any attribute order', () {
      final preview = parseOpenGraph('''
<!doctype html><html><head>
<title>Fallback title</title>
<meta property="og:title" content="Ferry times &amp; tickets">
<meta content='Leaves at 9:10 from pier 3.' property='og:description'>
<meta property="og:image" content="/img/ferry.jpg">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:site_name" content="Harbor">
<link rel="shortcut icon" href="/favicon.png">
</head><body><meta property="og:title" content="ignored"></body></html>
''', page)!;
      expect(preview.url, page.toString());
      expect(preview.title, 'Ferry times & tickets');
      expect(preview.description, 'Leaves at 9:10 from pier 3.');
      expect(preview.imageUri, 'https://example.com/img/ferry.jpg');
      expect(preview.imageWidth, 1200);
      expect(preview.imageHeight, 630);
      expect(preview.siteName, 'Harbor');
      expect(preview.faviconUri, 'https://example.com/favicon.png');
      expect(preview.isVideo, isFalse);
    });

    test('falls back to Twitter tags, <title> and /favicon.ico', () {
      final preview = parseOpenGraph('''
<head><title>  Plain
  title </title>
<meta name="twitter:description" content="Tweet text">
<meta name="twitter:image" content="https://cdn.example.com/a.png">
</head>''', page)!;
      expect(preview.title, 'Plain title');
      expect(preview.description, 'Tweet text');
      expect(preview.imageUri, 'https://cdn.example.com/a.png');
      expect(preview.faviconUri, 'https://example.com/favicon.ico');
    });

    test('detects videos', () {
      expect(
        parseOpenGraph(
          '<meta property="og:type" content="video.other">'
          '<meta property="og:title" content="Clip">',
          page,
        )!
            .isVideo,
        isTrue,
      );
      expect(
        parseOpenGraph(
          '<meta name="twitter:card" content="player">'
          '<meta property="og:title" content="Clip">',
          page,
        )!
            .isVideo,
        isTrue,
      );
    });

    test('drops unsafe image schemes and hidden characters', () {
      final preview = parseOpenGraph('''
<meta property="og:title" content="Hi\u202Ethere&#x200B;">
<meta property="og:image" content="javascript:alert(1)">
<link rel="icon" href="data:image/png;base64,AAAA">
''', page)!;
      expect(preview.title, 'Hithere');
      expect(preview.imageUri, isNull);
      expect(preview.faviconUri, 'https://example.com/favicon.ico');
    });

    test('truncates long text and strips tags', () {
      final preview = parseOpenGraph(
        '<meta property="og:title" content="&lt;b&gt;${'x' * 400}&lt;/b&gt;">',
        page,
      )!;
      expect(preview.title!.length, 300);
      expect(preview.title, endsWith('…'));
      expect(preview.title, isNot(contains('<b>')));
    });

    test('returns null without title, description or image', () {
      expect(
          parseOpenGraph('<head><meta charset="utf-8"></head>', page), isNull);
      expect(parseOpenGraph('', page), isNull);
    });
  });

  group('firstPreviewableLink', () {
    const policy = ChatLinkPolicy();

    test('finds the first http link', () {
      expect(
        firstPreviewableLink(
          'See https://a.com/x and https://b.com',
          policy,
        ),
        Uri.parse('https://a.com/x'),
      );
      expect(
        firstPreviewableLink('go to www.example.com.', policy),
        Uri.parse('https://www.example.com'),
      );
      expect(
        firstPreviewableLink('[docs](https://dart.dev/guides)', policy),
        Uri.parse('https://dart.dev/guides'),
      );
    });

    test('ignores code, mailto and disallowed schemes', () {
      expect(firstPreviewableLink('`https://a.com`', policy), isNull);
      expect(
        firstPreviewableLink('```\nhttps://a.com\n```', policy),
        isNull,
      );
      expect(firstPreviewableLink('[me](mailto:a@b.com)', policy), isNull);
      expect(
        firstPreviewableLink(
          'https://a.com',
          const ChatLinkPolicy(allowedSchemes: {'mailto'}),
        ),
        isNull,
      );
      expect(firstPreviewableLink('no links here', policy), isNull);
    });

    test('isOnlyLink', () {
      final link = Uri.parse('https://a.com/x');
      expect(isOnlyLink('  https://a.com/x ', link), isTrue);
      expect(isOnlyLink('look https://a.com/x', link), isFalse);
    });
  });

  group('ChatLinkPreviewStyle.layoutFor', () {
    const style = ChatLinkPreviewStyle(layout: ChatLinkPreviewLayout.auto);
    test('picks large for wide images and compact otherwise', () {
      expect(
        style.layoutFor(const ChatLinkPreview(
          url: 'u',
          imageUri: 'i',
          imageWidth: 1200,
          imageHeight: 630,
        )),
        ChatLinkPreviewLayout.large,
      );
      expect(
        style.layoutFor(const ChatLinkPreview(
          url: 'u',
          imageUri: 'i',
          imageWidth: 400,
          imageHeight: 400,
        )),
        ChatLinkPreviewLayout.compact,
      );
      expect(
        style.layoutFor(const ChatLinkPreview(url: 'u', imageUri: 'i')),
        ChatLinkPreviewLayout.compact,
      );
      expect(
        style.layoutFor(const ChatLinkPreview(url: 'u')),
        ChatLinkPreviewLayout.textOnly,
      );
    });
  });
}
