import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');

void main() {
  testWidgets('menu entries have keys from their IDs', (tester) async {
    final controller = ChatController(messages: [
      TextMessage(id: 'm', author: me, createdAt: DateTime.now(), text: 'Hi'),
    ]);
    addTearDown(controller.dispose);
    final custom = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUser: me,
            onSend: (_) {},
            onDeleteMessage: (_) {},
            localizations: ChatLocalizations.es,
            messageActionsBuilder: (context, message, defaults) => [
              ...defaults,
              ChatMessageAction(
                id: 'share',
                label: 'Compartir',
                onSelected: (m) => custom.add(m.id),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.longPress(find.byKey(const Key('chatx_bubble_m')));
    await tester.pumpAndSettle();

    for (final id in ['reply', 'copy', 'select', 'delete', 'share']) {
      expect(find.byKey(Key('chatx_menu_$id')), findsOneWidget, reason: id);
    }
    await tester.tap(find.byKey(const Key('chatx_menu_share')));
    await tester.pumpAndSettle();
    expect(custom, ['m']);
  });
}
