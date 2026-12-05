// End-to-end check of the slide bubble demo on a real device or emulator.
//
//   flutter test integration_test/slide_bubble_test.dart -d <device>

import 'package:chatx_example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Finder bubble(String id) => find.byKey(Key('chatx_bubble_$id'));
  Finder inBubble(String id, Finder finder) =>
      find.descendant(of: bubble(id), matching: finder);

  Future<void> openDemo(WidgetTester tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const ChatxExampleApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Slide bubble'), 200);
    await tester.tap(find.text('Slide bubble'));
    await tester.pumpAndSettle();
  }

  testWidgets('names and avatars render inside the bubbles', (tester) async {
    await openDemo(tester);
    expect(inBubble('s0', find.text('Leo Marín')), findsOneWidget);
    expect(inBubble('s0', find.text('Admin')), findsOneWidget);
    expect(find.byKey(const Key('chatx_slide_avatar_s0')), findsOneWidget);
    // Second message of the same group: no header.
    expect(find.byKey(const Key('chatx_slide_author_s1')), findsNothing);
    // Own messages never show a header.
    expect(find.byKey(const Key('chatx_slide_author_s3')), findsNothing);
    expect(inBubble('s2', find.text('Translate')), findsOneWidget);
  });

  testWidgets('the chips change the design live', (tester) async {
    await openDemo(tester);

    await tester.tap(find.text('Avatar inside'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chatx_slide_avatar_s0')), findsNothing);

    await tester.tap(find.text('Custom name'));
    await tester.pumpAndSettle();
    expect(inBubble('s0', find.text('@leo')), findsOneWidget);

    await tester.tap(find.text('Footer slot'));
    await tester.pumpAndSettle();
    expect(find.text('Translate'), findsNothing);
  });

  testWidgets('swipe toward the start stars the message', (tester) async {
    await openDemo(tester);
    await tester.timedDrag(
      bubble('s4'),
      const Offset(-140, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Starred: Saving us seats'), findsOneWidget);
  });

  testWidgets('swipe toward the end starts a reply', (tester) async {
    await openDemo(tester);
    final before = tester.getTopLeft(bubble('s2'));
    await tester.timedDrag(
      bubble('s2'),
      const Offset(140, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    // The bubble slides back horizontally. The reply banner pushes the list
    // up, so only x is compared.
    expect(tester.getTopLeft(bubble('s2')).dx, before.dx);
    expect(find.byKey(const Key('chatx_reply_banner')), findsOneWidget);
  });

  testWidgets('a short swipe does nothing', (tester) async {
    await openDemo(tester);
    await tester.timedDrag(
      bubble('s4'),
      const Offset(-30, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });
}
