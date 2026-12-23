import 'package:chatx/chatx.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');

TextMessage text(String id, int minute, {String? body}) => TextMessage(
      id: id,
      author: me,
      createdAt: DateTime(2026, 1, 1, 10, minute),
      text: body ?? 'message $id',
    );

void main() {
  late ChatController controller;
  late int notifications;
  late int contentChanges;

  setUp(() {
    controller = ChatController();
    notifications = 0;
    contentChanges = 0;
    controller.addListener(() => notifications++);
    controller.contentChanges.addListener(() => contentChanges++);
  });

  tearDown(() => controller.dispose());

  List<String> ids() => [for (final m in controller.messages) m.id];

  test('a page that overlaps a real-time message does not throw', () {
    controller.insert(text('live', 30));
    final inserted = controller.upsertAll([
      text('old1', 1),
      text('old2', 2),
      text('live', 30, body: 'from the page'),
    ]);
    expect(inserted, 2);
    expect(ids(), ['old1', 'old2', 'live']);
    expect(
        (controller.messageById('live')! as TextMessage).text, 'from the page');
    expect(notifications, 2); // insert + upsertAll
  });

  test('notifies listeners once for a whole page', () {
    controller.upsertAll([for (var i = 0; i < 50; i++) text('m$i', i)]);
    expect(notifications, 1);
    expect(controller.length, 50);
  });

  test('the last copy of a repeated ID wins', () {
    expect(
      controller
          .upsertAll([text('a', 1, body: 'first'), text('a', 1, body: 'last')]),
      1,
    );
    expect((controller.messageById('a')! as TextMessage).text, 'last');
  });

  test('content-only replacements notify content listeners only', () {
    controller.insertAll([text('a', 1), text('b', 2)]);
    notifications = 0;
    final watched = controller.watch('a');
    final inserted = controller.upsertAll([text('a', 1, body: 'edited')]);
    expect(inserted, 0);
    expect(notifications, 0);
    expect(contentChanges, 1);
    expect((watched.value as TextMessage).text, 'edited');
  });

  test('a new time moves the message, as update does', () {
    controller.insertAll([text('a', 1), text('b', 2), text('c', 3)]);
    final revision = controller.structureRevision;
    controller.upsertAll([text('a', 5), text('d', 4)]);
    expect(ids(), ['b', 'c', 'd', 'a']);
    expect(controller.structureRevision, isNot(revision));
    expect(controller.messageById('a')!.createdAt.minute, 5);
  });

  test('identical messages change nothing', () {
    final a = text('a', 1);
    controller.insert(a);
    notifications = 0;
    expect(controller.upsertAll([a]), 0);
    expect(notifications, 0);
    expect(contentChanges, 0);
  });

  test('does nothing after dispose', () {
    final other = ChatController()..dispose();
    expect(other.upsertAll([text('a', 1)]), 0);
  });

  test('conversationRevision changes only for a new conversation', () {
    final start = controller.conversationRevision;
    controller.setMessages([text('a', 1)]);
    expect(controller.conversationRevision, start);
    controller.setMessages([text('b', 1)], newConversation: true);
    expect(controller.conversationRevision, start + 1);
  });
}
