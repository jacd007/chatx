import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const bot = ChatUser(id: 'bot', name: 'Assistant');

void main() {
  late ChatController controller;

  setUp(() => controller = ChatController());
  tearDown(() => controller.dispose());

  TextMessage answer({String text = 'Hi', String id = 'ai'}) => TextMessage(
        id: id,
        author: bot,
        createdAt: DateTime.now(),
        text: text,
        isStreaming: true,
      );

  Future<void> pump(
    WidgetTester tester, {
    ChatInputBuilder? inputBuilder,
    Future<String> Function(ChatMessage)? onTranslate,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: (_) {},
            ai: ChatAiOptions(
              onStopGenerating: (_) {},
              onTranslate: onTranslate,
            ),
            builders: ChatBuilders(inputBuilder: inputBuilder),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('streamed tokens do not rebuild the input', (tester) async {
    var builds = 0;
    controller.insert(answer());
    await pump(
      tester,
      inputBuilder: (context, onSend, textController) {
        builds++;
        return const SizedBox(height: 48);
      },
    );
    final before = builds;
    for (var i = 0; i < 20; i++) {
      controller.appendText('ai', ' token');
      await tester.pump();
    }
    expect(builds, before);
  });

  testWidgets('the stop button follows the newest streaming answer',
      (tester) async {
    await pump(tester);
    final stop = find.byKey(const Key('chatx_stop_button'));
    expect(stop, findsNothing);

    controller.insert(answer());
    await tester.pump();
    expect(stop, findsOneWidget);
    controller.appendText('ai', ' more');
    await tester.pump();
    expect(stop, findsOneWidget);

    controller.completeStream('ai');
    await tester.pump();
    expect(stop, findsNothing);
  });

  testWidgets('the caret stays when translation is available', (tester) async {
    controller.insert(answer());
    await pump(tester, onTranslate: (_) async => 'Hola');
    expect(find.byKey(const Key('chatx_streaming_caret')), findsOneWidget);
    controller.completeStream('ai');
    await tester.pump();
    expect(find.byKey(const Key('chatx_streaming_caret')), findsNothing);
  });

  testWidgets('screen readers hear once when an answer ends', (tester) async {
    final announcements = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final data = (message as Map)['data'] as Map;
        if (message['type'] == 'announce') {
          announcements.add(data['message'] as String);
        }
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility, null),
    );

    await pump(tester);
    controller.insert(answer(text: ''));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      controller.appendText('ai', 'word ');
      await tester.pump();
    }
    expect(announcements, isEmpty);

    controller.completeStream('ai');
    await tester.pump();
    expect(announcements, ['Assistant finished answering']);

    // The user's own streamed messages are not announced.
    controller.insert(
      TextMessage(
        id: 'mine',
        author: me,
        createdAt: DateTime.now(),
        text: 'x',
        isStreaming: true,
      ),
    );
    await tester.pump();
    controller.completeStream('mine');
    await tester.pump();
    expect(announcements, hasLength(1));
  });
}
