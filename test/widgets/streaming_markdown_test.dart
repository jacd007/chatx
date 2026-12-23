import 'package:chatx/chatx.dart';
import 'package:chatx/src/markdown/markdown_parser.dart';
import 'package:chatx/src/markdown/syntax_highlighter.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const bot = ChatUser(id: 'bot', name: 'Bot');

Future<ChatController> pumpStreaming(
  WidgetTester tester, {
  int maxMarkdownLength = 100000,
}) async {
  final controller = ChatController();
  addTearDown(controller.dispose);
  controller.insert(
    TextMessage(
      id: 'answer',
      author: bot,
      createdAt: DateTime(2026, 12, 22, 10),
      text: '',
      isStreaming: true,
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChatView(
          controller: controller,
          currentUser: me,
          maxMarkdownLength: maxMarkdownLength,
          onSend: (_) {},
        ),
      ),
    ),
  );
  return controller;
}

void main() {
  setUp(MarkdownParser.clearCache);

  testWidgets('partial answers are not kept in the parse cache',
      (tester) async {
    final controller = await pumpStreaming(tester);
    for (var i = 0; i < 50; i++) {
      controller.appendText('answer', 'word$i ');
      await tester.pump();
    }
    expect(MarkdownParser.cacheLength, 0);

    controller.completeStream('answer');
    await tester.pumpAndSettle();
    expect(MarkdownParser.cacheLength, 1);
  });

  testWidgets('finished code blocks are not highlighted again per token',
      (tester) async {
    final controller = await pumpStreaming(tester);
    controller.appendText('answer', '```dart\nfinal a = 1;\n```\n\nThen ');
    await tester.pump();
    final before = SyntaxHighlighter.debugHighlightCount;

    for (var i = 0; i < 20; i++) {
      controller.appendText('answer', 'more ');
      await tester.pump();
    }
    expect(SyntaxHighlighter.debugHighlightCount, before);
  });

  testWidgets('text over maxMarkdownLength is shown as plain text',
      (tester) async {
    final controller = await pumpStreaming(tester, maxMarkdownLength: 20);
    controller.appendText('answer', '**short**');
    await tester.pump();
    expect(find.textContaining('**short**', findRichText: true), findsNothing);

    // Tokens are accepted only while the answer streams.
    controller
      ..appendText('answer', ' and **a long tail**')
      ..completeStream('answer');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('**short** and **a long tail**', findRichText: true),
      findsOneWidget,
    );
  });
}
