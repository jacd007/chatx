import 'package:chatx/chatx.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('watch after dispose returns the message without keeping it', () {
    final controller = ChatController(messages: [
      TextMessage(
        id: 'a',
        author: const ChatUser(id: 'me'),
        createdAt: DateTime(2026),
        text: 'Hi',
      ),
    ]);
    final before = controller.watch('a');
    controller.dispose();

    final first = controller.watch('a');
    final second = controller.watch('a');
    expect(first.value.id, 'a');
    // Not cached: nothing would ever free it.
    expect(identical(first, second), isFalse);
    expect(identical(first, before), isFalse);
  });
}
