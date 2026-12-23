import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana Ruiz');
const fake = ChatUser(id: 'fake', name: 'Ana Ruiz'); // same name, other user

TextMessage message(
  String id, {
  ChatUser author = me,
  String? text,
  int minutesAgo = 1,
  List<String>? mentionIds,
}) =>
    TextMessage(
      id: id,
      author: author,
      createdAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      text: text ?? 'message $id',
      mentionIds: mentionIds,
    );

void main() {
  late ChatController controller;
  late List<ChatOutgoing> sent;

  setUp(() {
    controller = ChatController(typingTimeout: const Duration(seconds: 5));
    sent = [];
  });
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    ValueChanged<ChatMessage>? onDelete,
    ValueChanged<ChatMessage>? onDeleteForEveryone,
    ChatDeleteConfirmation? confirmDelete,
    ValueChanged<ChatUser>? onMentionTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: sent.add,
            mentionableUsers: const [ana],
            onMentionTap: onMentionTap,
            onDeleteMessage: onDelete,
            confirmDelete: confirmDelete,
            moderation: ChatModerationOptions(
              onDeleteForEveryone: onDeleteForEveryone,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a picked mention is sent with its user', (tester) async {
    await pump(tester);
    final field = find.byKey(const Key('chatx_input_field'));
    await tester.enterText(field, 'Thanks @an');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chatx_mention_ana')));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'Thanks @Ana Ruiz and @Leo');
    await tester.tap(find.byKey(const Key('chatx_send_button')));
    await tester.pumpAndSettle();
    expect((sent.single as OutgoingText).mentions, [ana]);

    // Picks are cleared after sending; a typed name is not a pick.
    await tester.enterText(field, 'Hi @Ana Ruiz');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chatx_send_button')));
    await tester.pumpAndSettle();
    expect(sent, hasLength(2));
    expect((sent.last as OutgoingText).mentions, isEmpty);
  });

  testWidgets('mentionIds decides which names are mentions', (tester) async {
    final tapped = <String>[];
    controller.insertAll([
      message('real',
          author: fake,
          text: '@Ana Ruiz hi',
          minutesAgo: 2,
          mentionIds: ['ana']),
      message('spoof',
          author: fake, text: '@Ana Ruiz again', mentionIds: const []),
    ]);
    await pump(tester, onMentionTap: (u) => tapped.add(u.id));

    TapGestureRecognizer? mentionIn(String text) {
      final rich = tester.widget<RichText>(
        find.textContaining(text, findRichText: true),
      );
      TapGestureRecognizer? found;
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.text == '@Ana Ruiz') {
          found = span.recognizer as TapGestureRecognizer?;
        }
        return true;
      });
      return found;
    }

    mentionIn('hi')!.onTap!();
    expect(tapped, ['ana']);
    expect(mentionIn('again'), isNull);
  });

  group('confirmDelete', () {
    testWidgets('nothing is deleted when it says no', (tester) async {
      final deleted = <String>[];
      final asked = <bool>[];
      var answer = false;
      controller.insert(message('mine'));
      await pump(
        tester,
        onDelete: (m) => deleted.add('me:${m.id}'),
        onDeleteForEveryone: (m) => deleted.add('all:${m.id}'),
        confirmDelete: (context, m, {required forEveryone}) async {
          asked.add(forEveryone);
          return answer;
        },
      );

      Future<void> choose(String label) async {
        await tester.longPress(find.byKey(const Key('chatx_bubble_mine')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await choose('Delete');
      expect(deleted, isEmpty);
      answer = true;
      await choose('Delete for everyone');
      expect(asked, [false, true]);
      expect(deleted, ['all:mine']);
    });
  });

  testWidgets('typing users expire after typingTimeout', (tester) async {
    await pump(tester);
    controller.setTyping(ana, isTyping: true);
    await tester.pump(const Duration(seconds: 4));
    controller.setTyping(ana, isTyping: true); // still typing
    await tester.pump(const Duration(seconds: 4));
    expect(controller.typingUsers.value, [ana]);
    await tester.pump(const Duration(seconds: 2));
    expect(controller.typingUsers.value, isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('a replaced ID is not a new message', (tester) async {
    controller.insertAll([
      for (var i = 0; i < 30; i++)
        message('old$i', author: ana, minutesAgo: 60 - i),
    ]);
    controller.insert(message('tmp', minutesAgo: 0));
    await pump(tester);
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, 1500));
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('chatx_scroll_to_bottom'));
    expect(button.hitTestable(), findsOneWidget);

    controller.replaceId('tmp', 'srv');
    await tester.pumpAndSettle();
    // A new outgoing message would scroll to the bottom; this one stays.
    expect(button.hitTestable(), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chatx_bubble_srv')), findsOneWidget);
  });
}
