import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana');

void main() {
  late ChatController controller;

  setUp(() => controller = ChatController());
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    ValueChanged<Uri>? onLinkTap,
    ValueChanged<ChatMessage>? onMessageTap,
    ChatMessageMenuTrigger trigger = ChatMessageMenuTrigger.longPress,
    double textScale = 1,
    ChatLocalizations? localizations,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: (_) {},
            onLinkTap: onLinkTap,
            onMessageTap: onMessageTap,
            messageMenuTrigger: trigger,
            localizations: localizations,
            onReactionSelected: (_, __) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void message(String id, String text, {ChatUser author = ana}) =>
      controller.insert(
        TextMessage(
          id: id,
          author: author,
          createdAt: DateTime.now(),
          text: text,
          status: author == me ? MessageStatus.read : null,
        ),
      );

  // Focuses the bubble's own focus node, like Tab does.
  Future<void> focusBubble(WidgetTester tester, String id) async {
    final inside = tester.element(
      find
          .descendant(
            of: find.descendant(
              of: find.byKey(Key('chatx_bubble_$id')),
              matching: find.byType(InkWell),
            ),
            matching: find.byType(Padding),
          )
          .first,
    );
    Focus.of(inside).requestFocus();
    await tester.pump();
  }

  group('keyboard opens the message menu', () {
    for (final (name, press) in <(String, Future<void> Function(WidgetTester))>[
      ('Enter', (t) => t.sendKeyEvent(LogicalKeyboardKey.enter)),
      ('Space', (t) => t.sendKeyEvent(LogicalKeyboardKey.space)),
      (
        'context menu key',
        (t) => t.sendKeyEvent(LogicalKeyboardKey.contextMenu)
      ),
      (
        'Shift+F10',
        (t) async {
          await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await t.sendKeyEvent(LogicalKeyboardKey.f10);
          await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        },
      ),
    ]) {
      testWidgets(name, (tester) async {
        message('m', 'Hello');
        await pump(tester);
        await focusBubble(tester, 'm');
        await press(tester);
        await tester.pumpAndSettle();
        expect(find.text('Reply'), findsOneWidget);
      });
    }

    testWidgets('Enter keeps doing what a tap does', (tester) async {
      final tapped = <String>[];
      message('m', 'Hello');
      await pump(tester, onMessageTap: (m) => tapped.add(m.id));
      await focusBubble(tester, 'm');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tapped, ['m']);
      expect(find.text('Reply'), findsNothing);

      // Shift+F10 still reaches the menu.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsOneWidget);
    });
  });

  testWidgets('Enter on a button inside a bubble presses the button',
      (tester) async {
    final pressed = <String>[];
    controller.insert(
      TextMessage(
        id: 'bot',
        author: ana,
        createdAt: DateTime.now(),
        text: 'How can I help?',
        buttons: const [ChatMessageButton(id: 'track', label: 'Track order')],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: (_) {},
            contentCallbacks: ChatContentCallbacks(
              onMessageButton: (m, b) => pressed.add(b.id),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final inside = tester.element(
      find
          .descendant(
            of: find.byKey(const Key('chatx_button_bot_track')),
            matching: find.text('Track order'),
          )
          .first,
    );
    Focus.of(inside).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(pressed, ['track']);
    expect(find.text('Reply'), findsNothing);
  });

  testWidgets('the menu lists the links of a message', (tester) async {
    final opened = <Uri>[];
    message('m',
        'See [the guide](https://example.com/guide) and https://a.example');
    await pump(tester, onLinkTap: opened.add);
    await tester.longPress(find.byKey(const Key('chatx_bubble_m')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chatx_menu_links')));
    await tester.pumpAndSettle();
    debugPrint(tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .join(' | '));

    expect(find.byKey(const Key('chatx_links_sheet')), findsOneWidget);
    expect(find.text('the guide'), findsOneWidget);
    expect(find.text('https://example.com/guide'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chatx_link_1')));
    await tester.pumpAndSettle();
    expect(opened, [Uri.parse('https://a.example')]);
    expect(find.byKey(const Key('chatx_links_sheet')), findsNothing);
  });

  testWidgets('no Links entry without links or onLinkTap', (tester) async {
    message('a', 'No links here');
    message('b', 'https://example.com');
    await pump(tester);
    await tester.longPress(find.byKey(const Key('chatx_bubble_b')));
    await tester.pumpAndSettle();
    expect(find.text('Links'), findsNothing);
  });

  testWidgets('hover buttons are at least 44 x 44', (tester) async {
    message('m', 'Hi');
    await pump(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse
        .moveTo(tester.getCenter(find.byKey(const Key('chatx_bubble_m'))));
    await tester.pump();
    for (final key in ['chatx_hover_react_m', 'chatx_hover_more_m']) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.width, greaterThanOrEqualTo(44), reason: key);
      expect(size.height, greaterThanOrEqualTo(44), reason: key);
    }
  });

  testWidgets('the bubble footer fits at 3x text on a 320 px screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    controller.insertAll([
      TextMessage(
        id: 'e',
        author: me,
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
        editedAt: DateTime.now(),
        text: 'Sí',
        status: MessageStatus.read,
      ),
      TextMessage(
        id: 's',
        author: me,
        createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
        scheduledFor: DateTime.now().add(const Duration(days: 2)),
        text: 'Sí',
      ),
    ]);
    await pump(tester, textScale: 3, localizations: ChatLocalizations.es);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the spoiler tag is localized', (tester) async {
    controller.insert(
      ImageMessage(
        id: 'i',
        author: ana,
        createdAt: DateTime.now(),
        images: const [ChatImage(uri: 'https://example.com/a.png')],
        isSpoiler: true,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: (_) {},
            localizations: ChatLocalizations.en.copyWith(spoilerTag: 'Oculto'),
            builders: ChatBuilders(
              imageProviderBuilder: (_) => MemoryImage(_pixel),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Oculto'), findsOneWidget);
  });
}

final _pixel = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);
