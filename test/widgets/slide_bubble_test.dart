import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana');
final at = DateTime(2024, 3, 14, 9, 41);

TextMessage message(String id, {ChatUser author = ana, String? text}) {
  return TextMessage(
    id: id,
    author: author,
    createdAt: at,
    text: text ?? 'text $id',
  );
}

Finder bubble(String id) => find.byKey(Key('chatx_bubble_$id'));

Finder inBubble(String id, Finder finder) =>
    find.descendant(of: bubble(id), matching: finder);

void main() {
  late ChatController controller;

  setUp(() => controller = ChatController());
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    ChatSlideBubbleStyle? slideBubble = const ChatSlideBubbleStyle(),
    ChatSwipeActions? swipeActions,
    ChatSwipeAction? swipeAction = const ChatSwipeAction.reply(),
    bool showUserNames = true,
    bool showAvatars = true,
    TextDirection direction = TextDirection.ltr,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: ChatView(
              controller: controller,
              currentUser: me,
              onSend: (_) {},
              slideBubble: slideBubble,
              swipeActions: swipeActions,
              swipeAction: swipeAction,
              showUserNames: showUserNames,
              showAvatars: showAvatars,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('slide bubble', () {
    testWidgets('is off by default: the name stays outside the bubble',
        (tester) async {
      controller.insert(message('1'));
      await pump(tester, slideBubble: null);
      expect(find.text('Ana'), findsOneWidget);
      expect(inBubble('1', find.text('Ana')), findsNothing);
      expect(find.byKey(const Key('chatx_slide_author_1')), findsNothing);
    });

    testWidgets('shows the author name inside the bubble', (tester) async {
      controller.insert(message('1'));
      await pump(tester);
      expect(find.text('Ana'), findsOneWidget);
      expect(inBubble('1', find.text('Ana')), findsOneWidget);
    });

    testWidgets('only on the first incoming message of a group',
        (tester) async {
      controller
        ..insert(message('1'))
        ..insert(message('2'))
        ..insert(message('3', author: me));
      await pump(tester);
      expect(find.byKey(const Key('chatx_slide_author_1')), findsOneWidget);
      expect(find.byKey(const Key('chatx_slide_author_2')), findsNothing);
      expect(find.byKey(const Key('chatx_slide_author_3')), findsNothing);
    });

    testWidgets('respects showUserNames', (tester) async {
      controller.insert(message('1'));
      await pump(tester, showUserNames: false);
      expect(find.text('Ana'), findsNothing);
    });

    testWidgets('authorBuilder replaces the name with any widget',
        (tester) async {
      controller.insert(message('1'));
      await pump(
        tester,
        slideBubble: ChatSlideBubbleStyle(
          authorBuilder: (context, author, details) => Text(
            '★ ${author.name} · ${details.message.id}',
            key: const Key('custom_author'),
          ),
        ),
      );
      expect(inBubble('1', find.byKey(const Key('custom_author'))),
          findsOneWidget);
      expect(find.text('★ Ana · 1'), findsOneWidget);
    });

    testWidgets('authorColors gives each author a stable color',
        (tester) async {
      const colors = [Color(0xFF0F766E), Color(0xFF9333EA)];
      const style = ChatSlideBubbleStyle(authorColors: colors);
      expect(style.authorColorFor(ana), style.authorColorFor(ana));
      controller.insert(message('1'));
      await pump(tester, slideBubble: style);
      final name = tester.widget<Text>(
        find.byKey(const Key('chatx_slide_author_1')),
      );
      expect(name.style?.color, style.authorColorFor(ana));
      expect(colors, contains(name.style?.color));
    });

    testWidgets('the avatar stays outside by default', (tester) async {
      controller.insert(message('1'));
      await pump(tester);
      expect(find.byType(ChatAvatar), findsOneWidget);
      expect(inBubble('1', find.byType(ChatAvatar)), findsNothing);
    });

    testWidgets('the avatar can move inside the bubble', (tester) async {
      controller.insert(message('1'));
      await pump(
        tester,
        slideBubble: const ChatSlideBubbleStyle(
          avatarPlacement: ChatSlideAvatarPlacement.inside,
          insideAvatarSize: 28,
        ),
      );
      expect(find.byType(ChatAvatar), findsOneWidget);
      expect(inBubble('1', find.byType(ChatAvatar)), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('chatx_slide_avatar_1'))),
        const Size(28, 28),
      );
    });

    testWidgets('footerLeadingBuilder adds a widget before the time',
        (tester) async {
      controller.insert(message('1'));
      await pump(
        tester,
        slideBubble: ChatSlideBubbleStyle(
          footerLeadingBuilder: (context, details) =>
              const Text('Translate', key: Key('translate')),
        ),
      );
      final leading = find.byKey(const Key('translate'));
      expect(inBubble('1', leading), findsOneWidget);
      final time = inBubble('1', find.textContaining('9:41'));
      expect(
        tester.getTopRight(leading).dx,
        lessThan(tester.getTopLeft(time).dx),
      );
    });

    testWidgets('colors and gradients override the theme', (tester) async {
      const gradient = LinearGradient(colors: [Colors.orange, Colors.red]);
      controller
        ..insert(message('1'))
        ..insert(message('2', author: me));
      await pump(
        tester,
        slideBubble: const ChatSlideBubbleStyle(
          incomingColor: Colors.amber,
          outgoingGradient: gradient,
        ),
      );
      final incoming = tester.widget<Material>(bubble('1'));
      expect(incoming.color, Colors.amber);
      final decorated = tester.widget<DecoratedBox>(
        find
            .ancestor(of: bubble('2'), matching: find.byType(DecoratedBox))
            .first,
      );
      expect((decorated.decoration as ShapeDecoration).gradient, gradient);
    });

    testWidgets('the time reaches the end edge under a long name',
        (tester) async {
      controller.insert(message(
        '1',
        author: const ChatUser(id: 'x', name: 'Maximiliano de la Fuente'),
        text: 'ok',
      ));
      await pump(tester);
      final bubbleRect = tester.getRect(bubble('1'));
      final timeRect =
          tester.getRect(inBubble('1', find.textContaining('9:41')));
      final nameRect = tester.getRect(
        find.byKey(const Key('chatx_slide_author_1')),
      );
      expect(nameRect.width, greaterThan(timeRect.width));
      // Only the padding and the reserved tail space remain on the right.
      expect(bubbleRect.right - timeRect.right, lessThan(24));
    });

    testWidgets('media bubbles show the header without overflow',
        (tester) async {
      controller.insert(ImageMessage(
        id: 'img',
        author: ana,
        createdAt: at,
        images: const [ChatImage(uri: 'https://example.com/a.png')],
      ));
      await pump(tester);
      expect(tester.takeException(), isNull);
      expect(inBubble('img', find.text('Ana')), findsOneWidget);
    });
  });

  testWidgets('the menu copy of the bubble keeps the slide style',
      (tester) async {
    controller.insert(message('1'));
    await pump(
      tester,
      slideBubble: const ChatSlideBubbleStyle(incomingColor: Colors.amber),
    );
    await tester.longPress(bubble('1'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final copies = tester.widgetList<Material>(bubble('1'));
    expect(copies.length, greaterThanOrEqualTo(1));
    expect(copies.every((m) => m.color == Colors.amber), isTrue);
  });

  group('two-way swipe', () {
    late List<String> swiped;
    setUp(() => swiped = []);

    ChatSwipeActions actions({bool start = true, bool end = true}) {
      return ChatSwipeActions(
        towardStart: start
            ? ChatSwipeAction(
                icon: Icons.forward,
                label: 'Forward',
                onTriggered: (m) => swiped.add('start ${m.id}'),
              )
            : null,
        towardEnd: end
            ? ChatSwipeAction(
                icon: Icons.star,
                label: 'Star',
                onTriggered: (m) => swiped.add('end ${m.id}'),
              )
            : null,
      );
    }

    testWidgets('each direction runs its own action', (tester) async {
      controller.insert(message('1'));
      await pump(tester, swipeActions: actions());
      await tester.drag(bubble('1'), const Offset(120, 0));
      await tester.pumpAndSettle();
      await tester.drag(bubble('1'), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(swiped, ['end 1', 'start 1']);
    });

    testWidgets('works with the default bubbles too', (tester) async {
      controller.insert(message('1'));
      await pump(tester, slideBubble: null, swipeActions: actions());
      await tester.drag(bubble('1'), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(swiped, ['start 1']);
    });

    testWidgets('a short swipe runs nothing', (tester) async {
      controller.insert(message('1'));
      await pump(tester, swipeActions: actions());
      await tester.drag(bubble('1'), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(swiped, isEmpty);
    });

    testWidgets('a side without an action does not move', (tester) async {
      controller.insert(message('1'));
      await pump(tester, swipeActions: actions(start: false));
      final before = tester.getTopLeft(bubble('1'));
      final gesture = await tester.startGesture(tester.getCenter(bubble('1')));
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(tester.getTopLeft(bubble('1')), before);
      expect(find.byKey(const Key('chatx_swipe_icon')), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(swiped, isEmpty);
    });

    testWidgets('only the bubble moves, with the icon beside it',
        (tester) async {
      controller.insert(message('1'));
      await pump(tester, swipeActions: actions());
      final before = tester.getTopLeft(bubble('1'));
      final avatarBefore = tester.getTopLeft(find.byType(ChatAvatar));
      final gesture = await tester.startGesture(tester.getCenter(bubble('1')));
      await gesture.moveBy(const Offset(30, 0));
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(tester.getTopLeft(bubble('1')).dx, greaterThan(before.dx));
      expect(tester.getTopLeft(find.byType(ChatAvatar)), avatarBefore);
      final icon = find.byKey(const Key('chatx_swipe_icon'));
      expect(icon, findsOneWidget);
      expect(tester.getCenter(icon).dx,
          lessThan(tester.getTopLeft(bubble('1')).dx));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(bubble('1')), before);
    });

    testWidgets('replaces swipeAction', (tester) async {
      controller.insert(message('1'));
      await pump(tester, swipeActions: actions(end: false));
      await tester.drag(bubble('1'), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(controller.composer.replyingTo.value, isNull);
      expect(swiped, isEmpty);
    });

    testWidgets('the reply action starts a reply', (tester) async {
      controller.insert(message('1'));
      await pump(
        tester,
        swipeActions:
            const ChatSwipeActions(towardEnd: ChatSwipeAction.reply()),
      );
      await tester.drag(bubble('1'), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(controller.composer.replyingTo.value?.id, '1');
    });

    testWidgets('follows right-to-left layouts', (tester) async {
      controller.insert(message('1'));
      await pump(
        tester,
        swipeActions: actions(),
        direction: TextDirection.rtl,
      );
      await tester.drag(bubble('1'), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(swiped, ['end 1']);
    });

    testWidgets('screen readers get both actions', (tester) async {
      final handle = tester.ensureSemantics();
      controller.insert(message('1'));
      await pump(tester, swipeActions: actions());
      final node = tester.getSemantics(find
          .ancestor(
            of: bubble('1'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Semantics && w.properties.customSemanticsActions != null,
            ),
          )
          .first);
      final labels = node
          .getSemanticsData()
          .customSemanticsActionIds!
          .map((id) => CustomSemanticsAction.getAction(id)!.label);
      expect(labels, containsAll(['Forward', 'Star']));
      handle.dispose();
    });
  });

  testWidgets('ChatSlideBubble works on its own', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ChatSlideBubble(
              details: ChatMessageDetails(
                message: message('1'),
                isOutgoing: false,
                isFirstInGroup: true,
                isLastInGroup: true,
              ),
              style: const ChatSlideBubbleStyle(incomingColor: Colors.teal),
              footer: const Text('10:42'),
              child: const Text('See you there!'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('See you there!'), findsOneWidget);
    expect(find.text('10:42'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
