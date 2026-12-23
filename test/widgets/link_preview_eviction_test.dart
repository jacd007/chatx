import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me');
const ana = ChatUser(id: 'ana', name: 'Ana');

void main() {
  testWidgets('previews pushed out of a small cache stay on screen',
      (tester) async {
    final controller = ChatController(messages: [
      for (var i = 0; i < 4; i++)
        TextMessage(
          id: 'l$i',
          author: ana,
          createdAt: DateTime(2026, 1, 1, 10, i),
          text: 'https://site$i.example.com/page',
        ),
    ]);
    addTearDown(controller.dispose);
    var calls = 0;
    Widget view({required bool avatars}) => MaterialApp(
          home: Scaffold(
            body: ChatView(
              controller: controller,
              currentUser: me,
              onSend: (_) {},
              showAvatars: avatars,
              linkPreviews: ChatLinkPreviewOptions(
                cacheSize: 2,
                resolver: (url) async {
                  calls++;
                  await Future<void>.delayed(const Duration(milliseconds: 10));
                  return ChatLinkPreview(
                    url: url.toString(),
                    title: 'T ${url.host}',
                  );
                },
              ),
            ),
          ),
        );

    await tester.pumpWidget(view(avatars: true));
    await tester.pump(const Duration(milliseconds: 50));
    // A rebuild of the parent that has nothing to do with the links.
    await tester.pumpWidget(view(avatars: false));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('T site'), findsNWidgets(4));
    // Each link is asked once, even though the cache holds only two.
    expect(calls, 4);
  });
}
