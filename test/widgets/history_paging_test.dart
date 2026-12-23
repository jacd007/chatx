import 'dart:async';

import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana');

TextMessage message(String id, {int minutesAgo = 0}) => TextMessage(
      id: id,
      author: ana,
      createdAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      text: 'message $id',
    );

Widget chat(ChatController controller, Future<bool> Function() onLoadMore) =>
    MaterialApp(
      home: Scaffold(
        body: ChatView(
          controller: controller,
          currentUser: me,
          onSend: (_) {},
          onLoadMore: onLoadMore,
        ),
      ),
    );

void main() {
  testWidgets('a new conversation loads its history again', (tester) async {
    final controller = ChatController();
    addTearDown(controller.dispose);
    var calls = 0;
    controller.insert(message('room1'));
    await tester.pumpWidget(
      chat(controller, () async {
        calls++;
        return false; // The first room has no older messages.
      }),
    );
    await tester.pumpAndSettle();
    expect(calls, 1);

    controller.setMessages([message('room2')], newConversation: true);
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('a replaced conversation without newConversation keeps state',
      (tester) async {
    final controller = ChatController();
    addTearDown(controller.dispose);
    var calls = 0;
    controller.insert(message('a'));
    await tester.pumpWidget(
      chat(controller, () async {
        calls++;
        return false;
      }),
    );
    await tester.pumpAndSettle();

    controller.setMessages([message('a'), message('b')]);
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('another controller is checked for older messages',
      (tester) async {
    final first = ChatController();
    final second = ChatController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final calls = <ChatController>[];
    late ChatController current;
    Future<bool> load() async {
      calls.add(current);
      return false;
    }

    current = first;
    await tester.pumpWidget(chat(first, load));
    await tester.pumpAndSettle();
    current = second;
    await tester.pumpWidget(chat(second, load));
    await tester.pumpAndSettle();
    expect(calls, [first, second]);
  });

  testWidgets('a page still loading for the previous controller is ignored',
      (tester) async {
    final first = ChatController();
    final second = ChatController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final pending = Completer<bool>();
    var secondCalls = 0;

    await tester.pumpWidget(chat(first, () => pending.future));
    await tester.pump();

    await tester.pumpWidget(
      chat(second, () async {
        secondCalls++;
        second.upsertAll([message('old$secondCalls', minutesAgo: secondCalls)]);
        return secondCalls < 3;
      }),
    );
    await tester.pump();
    // The old page ends and says there is nothing more.
    pending.complete(false);
    await tester.pumpAndSettle();

    expect(secondCalls, 3);
    expect(second.length, 3);
  });
}
