import 'dart:async';

import 'package:chatx/chatx.dart';
import 'package:chatx/src/link_preview/link_preview_cache.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana');
final at = DateTime(2024, 3, 14, 9, 41);

TextMessage message(
  String id,
  String text, {
  ChatUser author = ana,
  ChatLinkPreview? linkPreview,
  bool isStreaming = false,
}) {
  return TextMessage(
    id: id,
    author: author,
    createdAt: at,
    text: text,
    linkPreview: linkPreview,
    isStreaming: isStreaming,
  );
}

const card = Key('chatx_link_preview');
const loading = Key('chatx_link_preview_loading');

ChatLinkPreview previewOf(Uri url) => ChatLinkPreview(
      url: url.toString(),
      title: 'Title of ${url.host}',
      siteName: 'Site',
    );

void main() {
  late ChatController controller;
  late List<Uri> asked;
  late List<(String, ChatLinkPreview)> resolved;
  late List<ChatOutgoing> sent;

  setUp(() {
    controller = ChatController();
    asked = [];
    resolved = [];
    sent = [];
  });
  tearDown(() => controller.dispose());

  Future<ChatLinkPreview?> resolver(Uri url) async {
    asked.add(url);
    return previewOf(url);
  }

  Future<void> pump(
    WidgetTester tester, {
    ChatLinkPreviewOptions? options,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: sent.add,
            onLinkTap: (_) {},
            linkPreviews: options,
          ),
        ),
      ),
    );
  }

  ChatLinkPreviewOptions options({
    ChatLinkPreviewResolver? resolve,
    bool resolveIncoming = true,
    ChatLinkPreviewStyle style = const ChatLinkPreviewStyle(),
    ChatLinkPreviewBuilder? builder,
  }) {
    return ChatLinkPreviewOptions(
      resolver: resolve ?? resolver,
      resolveIncoming: resolveIncoming,
      style: style,
      builder: builder,
      onResolved: (m, p) => resolved.add((m.id, p)),
    );
  }

  group('messages', () {
    testWidgets('without options, nothing is resolved', (tester) async {
      controller.insert(message('1', 'Look https://a.com'));
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(card), findsNothing);
    });

    testWidgets('a preview set on the message wins', (tester) async {
      controller.insert(message(
        '1',
        'Look https://a.com',
        linkPreview: const ChatLinkPreview(url: 'https://a.com', title: 'Set'),
      ));
      await pump(tester, options: options());
      await tester.pumpAndSettle();
      expect(find.text('Set'), findsOneWidget);
      expect(asked, isEmpty);
      expect(resolved, isEmpty);
    });

    testWidgets('resolves, shows a skeleton, then the card', (tester) async {
      final completer = Completer<ChatLinkPreview?>();
      controller.insert(message('1', 'Look https://a.com/x'));
      await pump(
        tester,
        options: options(resolve: (url) {
          asked.add(url);
          return completer.future;
        }),
      );
      await tester.pump();
      expect(find.byKey(loading), findsOneWidget);
      expect(asked, [Uri.parse('https://a.com/x')]);

      completer.complete(previewOf(Uri.parse('https://a.com/x')));
      await tester.pumpAndSettle();
      expect(find.byKey(loading), findsNothing);
      expect(find.text('Title of a.com'), findsOneWidget);
      expect(resolved.single.$1, '1');
    });

    testWidgets('one request per link, one report per message', (tester) async {
      controller
        ..insert(message('1', 'https://a.com'))
        ..insert(message('2', 'again https://a.com'));
      await pump(tester, options: options());
      await tester.pumpAndSettle();
      expect(asked, hasLength(1));
      expect(find.byKey(card), findsNWidgets(2));
      expect(resolved.map((r) => r.$1), unorderedEquals(['1', '2']));
    });

    testWidgets('no card when the resolver returns null or throws',
        (tester) async {
      controller
        ..insert(message('1', 'https://none.com'))
        ..insert(message('2', 'https://boom.com'));
      await pump(
        tester,
        options: options(resolve: (url) async {
          if (url.host == 'boom.com') throw StateError('boom');
          return null;
        }),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(card), findsNothing);
      expect(find.byKey(loading), findsNothing);
      expect(resolved, isEmpty);
    });

    testWidgets('resolveIncoming false keeps other users private',
        (tester) async {
      controller
        ..insert(message('1', 'https://theirs.com'))
        ..insert(message('2', 'https://mine.com', author: me));
      await pump(tester, options: options(resolveIncoming: false));
      await tester.pumpAndSettle();
      expect(asked, [Uri.parse('https://mine.com')]);
    });

    testWidgets('links in code and streaming answers are skipped',
        (tester) async {
      controller
        ..insert(message('1', '`https://code.com`'))
        ..insert(message('2', 'https://stream.com', isStreaming: true));
      await pump(tester, options: options());
      // The streaming cursor never settles.
      await tester.pump(const Duration(seconds: 1));
      expect(asked, isEmpty);

      controller.update(message('2', 'https://stream.com'));
      await tester.pumpAndSettle();
      expect(asked, [Uri.parse('https://stream.com')]);
    });

    testWidgets('hideLinkPreview turns previews off for a message',
        (tester) async {
      controller.insert(TextMessage(
        id: '1',
        author: me,
        createdAt: at,
        text: 'https://a.com',
        hideLinkPreview: true,
        linkPreview: const ChatLinkPreview(url: 'https://a.com', title: 'X'),
      ));
      await pump(tester, options: options());
      await tester.pumpAndSettle();
      expect(find.byKey(card), findsNothing);
      expect(asked, isEmpty);
    });

    testWidgets('hideUrlWhenAlone shows only the card', (tester) async {
      controller
        ..insert(message('1', 'https://a.com'))
        ..insert(message('2', 'Look https://b.com'));
      await pump(
        tester,
        options: options(
          style: const ChatLinkPreviewStyle(hideUrlWhenAlone: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('https://a.com'), findsNothing);
      expect(find.text('Title of a.com'), findsOneWidget);
      expect(find.textContaining('Look'), findsOneWidget);
    });

    testWidgets('layouts, favicon and video badge', (tester) async {
      controller.insert(message('1', 'https://a.com'));
      await pump(
        tester,
        options: options(
          style: const ChatLinkPreviewStyle(
            layout: ChatLinkPreviewLayout.compact,
          ),
          resolve: (url) async => ChatLinkPreview(
            url: url.toString(),
            title: 'Clip',
            imageUri: 'https://a.com/i.png',
            faviconUri: 'https://a.com/f.png',
            isVideo: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('chatx_link_preview_image'))),
        const Size(64, 64),
      );
      expect(
          find.byKey(const Key('chatx_link_preview_favicon')), findsOneWidget);
      expect(find.byKey(const Key('chatx_link_preview_play')), findsOneWidget);
    });

    testWidgets('builder replaces the card', (tester) async {
      controller.insert(message('1', 'https://a.com'));
      await pump(
        tester,
        options: options(
          builder: (context, preview, details) =>
              Text('custom ${preview.title} ${details?.message.id}'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('custom Title of a.com 1'), findsOneWidget);
      expect(find.byKey(card), findsNothing);
    });

    testWidgets('image captions get previews too', (tester) async {
      controller.insert(ImageMessage(
        id: 'img',
        author: ana,
        createdAt: at,
        images: const [ChatImage(uri: 'https://a.com/p.png')],
        caption: 'Menu: https://food.com',
      ));
      await pump(tester, options: options());
      await tester.pumpAndSettle();
      expect(find.text('Title of food.com'), findsOneWidget);
    });

    testWidgets('tapping the card opens the link', (tester) async {
      final tapped = <Uri>[];
      controller.insert(message('1', 'https://a.com'));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: (_) {},
            onLinkTap: tapped.add,
            linkPreviews: options(),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Title of a.com'));
      expect(tapped, [Uri.parse('https://a.com')]);
    });
  });

  group('composer', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('chatx_input_field')), text);
      await tester.pump();
    }

    Future<void> send(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('chatx_send_button')));
      await tester.pumpAndSettle();
    }

    const banner = Key('chatx_composer_link_preview');

    testWidgets('shows the preview after the debounce and sends it',
        (tester) async {
      await pump(tester, options: options());
      await type(tester, 'Read https://a.com');
      expect(find.byKey(banner), findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.byKey(banner), findsOneWidget);
      expect(find.text('Title of a.com'), findsOneWidget);

      await send(tester);
      final outgoing = sent.single as OutgoingText;
      expect(outgoing.linkPreview?.title, 'Title of a.com');
      expect(find.byKey(banner), findsNothing);
    });

    testWidgets('closing it sends no preview until the link changes',
        (tester) async {
      await pump(tester, options: options());
      await type(tester, 'https://a.com');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chatx_link_preview_close')));
      await tester.pumpAndSettle();
      expect(find.byKey(banner), findsNothing);

      await type(tester, 'https://a.com nice');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.byKey(banner), findsNothing);

      await send(tester);
      final outgoing = sent.single as OutgoingText;
      expect(outgoing.linkPreview, isNull);
      expect(outgoing.linkPreviewDismissed, isTrue);

      await type(tester, 'https://b.com');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.byKey(banner), findsOneWidget);
    });

    testWidgets('showInComposer false keeps the input clean', (tester) async {
      await pump(
        tester,
        options: ChatLinkPreviewOptions(
          resolver: resolver,
          showInComposer: false,
        ),
      );
      await type(tester, 'https://a.com');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byKey(banner), findsNothing);
      expect(asked, isEmpty);
    });
  });

  test('the cache keeps the newest links', () async {
    final cache = LinkPreviewCache(2);
    final a = Uri.parse('https://a.com');
    final b = Uri.parse('https://b.com');
    final c = Uri.parse('https://c.com');
    var calls = 0;
    Future<ChatLinkPreview?> count(Uri url) async {
      calls++;
      return previewOf(url);
    }

    await Future.wait([cache.resolve(a, count), cache.resolve(a, count)]);
    expect(calls, 1);
    await cache.resolve(b, count);
    cache.get(a); // a is now the newest
    await cache.resolve(c, count);
    expect(cache.isResolved(a), isTrue);
    expect(cache.isResolved(b), isFalse);
    expect(cache.isResolved(c), isTrue);
    cache.dispose();
  });
}
