import 'package:chatx/chatx.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana');

TextMessage text(String id, int minute, {MessageStatus? status}) => TextMessage(
      id: id,
      author: me,
      createdAt: DateTime(2026, 1, 1, 10, minute),
      text: 'message $id',
      status: status,
    );

void main() {
  late ChatController controller;

  setUp(() => controller = ChatController());
  tearDown(() => controller.dispose());

  group('reactions', () {
    test('setReaction is idempotent', () {
      controller.insert(text('a', 1));
      // Optimistic add, then the server echo of the same reaction.
      controller.setReaction('a', '👍', 'me', reacted: true);
      controller.setReaction('a', '👍', 'me', reacted: true);
      expect(controller.messageById('a')!.reactions.single.userIds, ['me']);

      controller.setReaction('a', '👍', 'me', reacted: false);
      controller.setReaction('a', '👍', 'me', reacted: false);
      expect(controller.messageById('a')!.reactions, isEmpty);
      expect(controller.setReaction('x', '👍', 'me', reacted: true), isFalse);
    });

    test('setReactions replaces the state and drops empty ones', () {
      controller.insert(text('a', 1));
      controller.toggleReaction('a', '❤️', 'me');
      controller.setReactions('a', const [
        ChatReaction(emoji: '👍', userIds: ['ana', 'leo']),
        ChatReaction(emoji: '😂', userIds: []),
      ]);
      expect(controller.messageById('a')!.reactions, const [
        ChatReaction(emoji: '👍', userIds: ['ana', 'leo']),
      ]);
    });
  });

  group('status', () {
    test('only moves forward', () {
      controller.insert(text('a', 1, status: MessageStatus.sending));
      expect(controller.updateStatus('a', MessageStatus.delivered), isTrue);
      // A late "sent" report.
      expect(controller.updateStatus('a', MessageStatus.sent), isFalse);
      expect(controller.messageById('a')!.status, MessageStatus.delivered);
      expect(controller.updateStatus('a', MessageStatus.read), isTrue);
      expect(controller.updateStatus('a', MessageStatus.delivered), isFalse);
      expect(controller.messageById('a')!.status, MessageStatus.read);
    });

    test('failed until delivered, and retry from failed', () {
      controller.insertAll([
        text('a', 1, status: MessageStatus.sent),
        text('b', 2, status: MessageStatus.delivered),
      ]);
      expect(controller.updateStatus('a', MessageStatus.failed), isTrue);
      expect(controller.updateStatus('a', MessageStatus.sending), isTrue);
      expect(controller.updateStatus('a', MessageStatus.queued), isTrue);
      expect(controller.updateStatus('b', MessageStatus.failed), isFalse);
    });

    test('force sets any status', () {
      controller.insert(text('a', 1, status: MessageStatus.read));
      expect(
        controller.updateStatus('a', MessageStatus.sent, force: true),
        isTrue,
      );
      expect(controller.messageById('a')!.status, MessageStatus.sent);
    });
  });

  group('streaming', () {
    TextMessage answer() => TextMessage(
          id: 'ai',
          author: ana,
          createdAt: DateTime(2026, 1, 1, 10),
          text: '',
          isStreaming: true,
        );

    test('tokens after completeStream are dropped', () {
      controller
        ..insert(answer())
        ..appendText('ai', 'Hello')
        ..completeStream('ai');
      expect(controller.appendText('ai', ' late'), isFalse);
      expect((controller.messageById('ai')! as TextMessage).text, 'Hello');
    });

    test('tokens of an earlier answer are dropped after regeneration', () {
      controller.insert(answer());
      final first =
          (controller.messageById('ai')! as TextMessage).versions.length;
      controller
        ..appendText('ai', 'One', version: first)
        ..startRegeneration('ai');
      final second =
          (controller.messageById('ai')! as TextMessage).versions.length;
      expect(controller.appendText('ai', ' late', version: first), isFalse);
      expect(controller.appendText('ai', 'Two', version: second), isTrue);
      expect((controller.messageById('ai')! as TextMessage).text, 'Two');
    });
  });

  group('replaceId', () {
    test('keeps finding the message by its temporary ID', () {
      controller.insertAll([text('tmp', 1), text('b', 2)]);
      final watched = controller.watch('tmp');
      controller
        ..pin('tmp')
        ..toggleSaved('tmp')
        ..composer.startReply(controller.messageById('tmp')!);

      expect(controller.replaceId('tmp', 'srv1'), isTrue);
      expect(controller.messageById('srv1')!.id, 'srv1');
      expect(controller.messageById('tmp')!.id, 'srv1');
      expect(controller.contains('tmp'), isTrue);
      expect(controller.resolveId('tmp'), 'srv1');
      expect(controller.previousIdOf('srv1'), 'tmp');
      expect(identical(controller.watch('tmp'), watched), isTrue);
      expect(watched.value.id, 'srv1');
      expect(controller.pinnedIds.value, ['srv1']);
      expect(controller.savedIds.value, {'srv1'});
      expect(controller.composer.replyingTo.value!.id, 'srv1');
      expect(controller.messages.map((m) => m.id), ['srv1', 'b']);
    });

    test('keeps the message type and follows chains', () {
      controller.insert(
        ImageMessage(
          id: 'a',
          author: me,
          createdAt: DateTime(2026),
          images: const [ChatImage(uri: 'https://x.y/a.png')],
        ),
      );
      controller
        ..replaceId('a', 'b')
        ..replaceId('b', 'c');
      expect(controller.messageById('a'), isA<ImageMessage>());
      expect(controller.messageById('a')!.id, 'c');
      expect(controller.previousIdOf('c'), 'a');
    });

    test('refuses unknown or taken IDs', () {
      controller.insertAll([text('a', 1), text('b', 2)]);
      expect(controller.replaceId('x', 'y'), isFalse);
      expect(controller.replaceId('a', 'b'), isFalse);
      expect(controller.replaceId('a', 'a'), isTrue);
    });

    test('remove works with the temporary ID', () {
      controller.insert(text('tmp', 1));
      controller.replaceId('tmp', 'srv');
      expect(controller.remove('tmp'), isTrue);
      expect(controller.isEmpty, isTrue);
    });
  });

  test('restoreDraft puts the text and reply back', () {
    controller.insert(text('a', 1));
    final replyTo = controller.messageById('a')!;
    controller.composer.restoreDraft(OutgoingText('hello', replyTo: replyTo));
    expect(controller.composer.draft.value, 'hello');
    expect(controller.composer.replyingTo.value, replyTo);
  });

  test('mentionIds is part of equality and copyWith', () {
    final a = text('a', 1).copyWith(mentionIds: ['ana']);
    expect(a.mentionIds, ['ana']);
    expect(a == text('a', 1), isFalse);
    expect(a.copyWith(clearMentionIds: true).mentionIds, isNull);
  });
}
