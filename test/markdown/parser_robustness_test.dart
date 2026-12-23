import 'package:chatx/src/markdown/markdown_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Deepest chain of quotes, styles and links in [node].
int depthOf(Object node) => switch (node) {
      final List<Object?> list => list.fold(
          0,
          (deepest, child) =>
              child == null ? deepest : _max(deepest, depthOf(child)),
        ),
      MdQuote(:final children) => 1 + depthOf(children),
      MdParagraph(:final children) => depthOf(children),
      MdHeading(:final children) => depthOf(children),
      MdStyled(:final children) => 1 + depthOf(children),
      MdLink(:final children) => 1 + depthOf(children),
      _ => 0,
    };

int _max(int a, int b) => a > b ? a : b;

void main() {
  group('hostile input', () {
    // Each of these took seconds, or overflowed the stack, with the
    // previous parser. A linear parser handles them in milliseconds; the
    // bound leaves room for slow CI machines.
    final inputs = <String, String>{
      'deeply nested quotes': '> ' * 20000,
      'unclosed bold': '**a ' * 25000,
      'unclosed italic': '_a ' * 33000,
      'run of stars': '*' * 50000,
      'unclosed strike': '~~a ' * 25000,
      'unclosed spoilers': '||' * 25000,
      'unclosed links': '[a](' * 25000,
      'unclosed brackets': '[' * 100000,
      'heading of hashes': '# ${'# ' * 20000}x',
      'deep emphasis': '${'*a ' * 5000}b${' a*' * 5000}',
      'deep links': '${'[' * 5000}a${'](x)' * 5000}',
    };
    for (final entry in inputs.entries) {
      test('${entry.key} parses in linear time', () {
        final watch = Stopwatch()..start();
        final blocks = MarkdownParser.parse(entry.value);
        expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
        expect(depthOf(blocks), lessThanOrEqualTo(MarkdownParser.maxNesting));
      });
    }

    test('quotes deeper than the limit are shown as text', () {
      final blocks = MarkdownParser.parse('${'> ' * 40}deep');
      var node = blocks.single;
      var depth = 0;
      while (node is MdQuote) {
        depth++;
        node = node.children.single;
      }
      expect(depth, MarkdownParser.maxNesting);
      expect(
        MarkdownParser.toPlainText('${'> ' * 40}deep'),
        '${'> ' * 8}deep',
      );
    });

    test('nesting up to the limit still renders', () {
      final blocks = MarkdownParser.parse('${'> ' * 3}**a [b](https://x.y)**');
      expect(depthOf(blocks), 5);
    });
  });

  group('maxLength', () {
    test('longer text is one paragraph of plain text', () {
      final text = '**bold** ${'a' * 20}';
      expect(MarkdownParser.parse(text, maxLength: 10), [
        MdParagraph([MdText(text)]),
      ]);
    });

    test('text at the limit is parsed', () {
      expect(MarkdownParser.parse('**b**', maxLength: 5), [
        const MdParagraph([
          MdStyled(MdStyle.bold, [MdText('b')]),
        ]),
      ]);
    });
  });

  group('parseCached', () {
    setUp(MarkdownParser.clearCache);

    test('store: false reads the cache without filling it', () {
      MarkdownParser.parseCached('partial', store: false);
      expect(MarkdownParser.cacheLength, 0);

      final stored = MarkdownParser.parseCached('final');
      expect(MarkdownParser.cacheLength, 1);
      expect(
        identical(MarkdownParser.parseCached('final', store: false), stored),
        isTrue,
      );
    });
  });

  group('headings', () {
    MdBlock single(String line) => MarkdownParser.parse(line).single;

    test('keep the previous rules', () {
      expect(single('# Title'), const MdHeading(1, [MdText('Title')]));
      expect(
          single('   ###\tTitle ##  '), const MdHeading(3, [MdText('Title')]));
      expect(single('# C#'), const MdHeading(1, [MdText('C')]));
      expect(single('# '), const MdHeading(1, []));
      expect(single('####### seven'), isA<MdParagraph>());
      expect(single('    # indented'), isA<MdParagraph>());
      expect(single('#nospace'), isA<MdParagraph>());
      expect(single('# a\rb'), isA<MdParagraph>());
    });
  });
}
