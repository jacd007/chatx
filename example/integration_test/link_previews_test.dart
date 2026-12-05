// End-to-end check of the link previews demo on a real device or emulator.
//
//   flutter test integration_test/link_previews_test.dart -d <device>

import 'package:chatx_example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const loading = Key('chatx_link_preview_loading');
  const composer = Key('chatx_composer_link_preview');

  Future<void> openDemo(WidgetTester tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const ChatxExampleApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Link previews'), 200);
    // Bring it well inside the screen, away from the gesture bar.
    await tester.ensureVisible(find.text('Link previews'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link previews'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('messages show a skeleton, then their cards', (tester) async {
    await openDemo(tester);
    expect(find.byKey(loading), findsWidgets);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byKey(loading), findsNothing);
    expect(find.text('Sunset from the top deck'), findsOneWidget);
    expect(find.byKey(const Key('chatx_link_preview_play')), findsOneWidget);
    // The lone URL is hidden behind its card.
    expect(find.text('https://trails.example/coastal-walk'), findsNothing);
  });

  testWidgets('typing a link previews it, sending keeps it', (tester) async {
    await openDemo(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('chatx_input_field')),
      'Tickets https://harbor.example/ferry',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(composer),
        matching: find.text('Island ferry: times and tickets'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('chatx_send_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(composer), findsNothing);
    // The new bubble carries the card it was sent with.
    final bubble = find
        .ancestor(
          of: find.textContaining('Tickets', findRichText: true),
          matching: find.byWidgetPredicate((widget) {
            final key = widget.key;
            return key is ValueKey<String> &&
                key.value.startsWith('chatx_bubble_');
          }),
        )
        .first;
    expect(
      find.descendant(
        of: bubble,
        matching: find.text('Island ferry: times and tickets'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('closing the preview sends the text alone', (tester) async {
    await openDemo(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('chatx_input_field')),
      'https://trails.example/coastal-walk again',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chatx_link_preview_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(composer), findsNothing);
    await tester.tap(find.byKey(const Key('chatx_send_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.textContaining('again'), findsOneWidget);
    // Only the earlier message shows the card; the new one stays plain.
    expect(find.text('Coastal walk, 6 km'), findsOneWidget);
  });

  testWidgets('layouts change live', (tester) async {
    await openDemo(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();
    final images = find.byKey(const Key('chatx_link_preview_image'));
    for (final element in images.evaluate()) {
      expect(tester.getSize(find.byWidget(element.widget)), const Size(64, 64));
    }
  });
}
