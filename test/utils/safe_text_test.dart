import 'package:chatx/chatx.dart';
import 'package:chatx/src/material.dart';
import 'package:chatx/src/utils/display_name.dart';
import 'package:chatx/src/utils/punycode.dart';
import 'package:flutter_test/flutter_test.dart';

const me = ChatUser(id: 'me', name: 'Me');
const ana = ChatUser(id: 'ana', name: 'Ana');

void main() {
  group('Punycode', () {
    test('encodes labels like RFC 3492', () {
      expect(Punycode.encode('bücher'), 'bcher-kva');
      expect(Punycode.encode('münchen'), 'mnchen-3ya');
      expect(Punycode.encode('пример'), 'e1afmkfd');
      expect(Punycode.encode('españa'), 'espaa-rta');
      expect(Punycode.encode('mіbanco'), 'mbanco-pvf'); // Cyrillic і
      expect(Punycode.encode('аррӏе'), '80ak6aa92e'); // all Cyrillic
    });

    test('converts hosts as Uri gives them', () {
      expect(
        Punycode.toAsciiHost(Uri.parse('https://mіbanco.com').host),
        'xn--mbanco-pvf.com',
      );
      expect(Punycode.toAsciiHost('Dart.DEV'), 'dart.dev');
      expect(Punycode.toAsciiHost('xn--espaa-rta.es'), 'xn--espaa-rta.es');
      expect(Punycode.toAsciiHost('bad%zzhost'), 'bad%zzhost');
    });
  });

  group('deceptive links with international hosts', () {
    const policy = ChatLinkPolicy();

    test('the same host in Unicode and punycode is not deceptive', () {
      expect(
        policy.isDeceptive('españa.es', Uri.parse('https://xn--espaa-rta.es')),
        isFalse,
      );
      expect(
        policy.isDeceptive('españa.es', Uri.parse('https://españa.es/x')),
        isFalse,
      );
    });

    test('a look-alike host is deceptive', () {
      expect(
        policy.isDeceptive('mibanco.com', Uri.parse('https://mіbanco.com')),
        isTrue,
      );
    });

    Future<String> shown(WidgetTester tester, String text) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChatText(text, onLinkTap: (_) {})),
        ),
      );
      return tester.widget<RichText>(find.byType(RichText)).text.toPlainText();
    }

    testWidgets('the revealed host is shown in punycode', (tester) async {
      expect(
        await shown(tester, '[mibanco.com](https://mіbanco.com)'),
        '\u2068mibanco.com\u2069 (\u2066xn--mbanco-pvf.com\u2069)',
      );
    });

    testWidgets('a whole-script look-alike is shown in punycode',
        (tester) async {
      expect(
        await shown(tester, '[apple.com](https://аррӏе.com)'),
        '\u2068apple.com\u2069 (\u2066xn--80ak6aa92e.com\u2069)',
      );
    });

    testWidgets('bidi controls in a label cannot reorder the host',
        (tester) async {
      final text = await shown(
        tester,
        '[\u202Emoc.knab\u2067](https://evil.com)',
      );
      expect(text, '\u2068moc.knab\u2069 (\u2066evil.com\u2069)');
    });
  });

  group('message text', () {
    test('stripOverrides removes only embeddings and overrides', () {
      expect(
        ChatTextSanitizer.stripOverrides('invoice\u202Efdp.exe'),
        'invoicefdp.exe',
      );
      for (final unit in [0x202A, 0x202B, 0x202C, 0x202D, 0x202E]) {
        expect(
          ChatTextSanitizer.stripOverrides('a${String.fromCharCode(unit)}b'),
          'ab',
        );
      }
      // Marks and isolates that Arabic and Hebrew text needs stay.
      const arabic = 'السعر\u200F 120 \u2067دولار\u2069 \u200E';
      expect(
          identical(ChatTextSanitizer.stripOverrides(arabic), arabic), isTrue);
    });

    Widget chat(ChatController controller, {bool sanitize = true}) =>
        MaterialApp(
          home: Scaffold(
            body: sanitize
                ? ChatView(
                    controller: controller, currentUser: me, onSend: (_) {})
                : ChatView(
                    controller: controller,
                    currentUser: me,
                    onSend: (_) {},
                    textSanitizer: ChatTextSanitizer.none,
                  ),
          ),
        );

    test('null means the default sanitizer', () {
      final controller = ChatController();
      addTearDown(controller.dispose);
      final view = ChatView(
        controller: controller,
        currentUser: me,
        onSend: (_) {},
        // A wrapper that forwards an optional value passes null.
        // ignore: avoid_redundant_argument_values
        textSanitizer: null,
      );
      expect(view.textSanitizer('a\u202Eb'), 'ab');
    });

    testWidgets('ChatView removes overrides by default', (tester) async {
      final controller = ChatController();
      addTearDown(controller.dispose);
      controller.insert(TextMessage(
        id: '1',
        author: ana,
        createdAt: DateTime.now(),
        text: 'factura\u202Efdp.exe',
      ));
      await tester.pumpWidget(chat(controller));
      expect(find.textContaining('facturafdp.exe', findRichText: true),
          findsOneWidget);

      await tester.pumpWidget(chat(controller, sanitize: false));
      await tester.pumpAndSettle();
      expect(find.textContaining('factura\u202Efdp.exe', findRichText: true),
          findsOneWidget);
    });
  });

  group('names', () {
    test('blank-looking fillers and invisible operators are removed', () {
      expect(sanitizeName('\u3164'), isNull);
      expect(sanitizeName('\u115F\u1160\uFFA0'), isNull);
      expect(
          sanitizeName('Ba\u00ADnk\u2062 Sup\u034Fport\u180E'), 'Bank Support');
    });
  });
}
