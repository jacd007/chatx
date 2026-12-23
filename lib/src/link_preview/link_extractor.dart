import '../markdown/chat_link_policy.dart';
import '../markdown/markdown_parser.dart';

/// Finds the first link of [text] that can have a preview: an `http` or
/// `https` link allowed by [policy], outside code.
///
/// Returns `null` when there is none.
Uri? firstPreviewableLink(String text, ChatLinkPolicy policy) {
  if (text.isEmpty) return null;
  final lower = text.toLowerCase();
  // Fast path: most messages have no link at all.
  if (!lower.contains('http') && !lower.contains('www.')) return null;
  for (final block in MarkdownParser.parseCached(text)) {
    final found = _inBlock(block, policy);
    if (found != null) return found;
  }
  return null;
}

/// Whether [text] is only one link, ignoring surrounding spaces.
bool isOnlyLink(String text, Uri link) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) return false;
  final value =
      trimmed.toLowerCase().startsWith('www.') ? 'https://$trimmed' : trimmed;
  return Uri.tryParse(value) == link;
}

Uri? _inBlock(MdBlock block, ChatLinkPolicy policy) {
  switch (block) {
    case MdParagraph(:final children):
    case MdHeading(:final children):
      return _inInlines(children, policy);
    case MdQuote(:final children):
      for (final child in children) {
        final found = _inBlock(child, policy);
        if (found != null) return found;
      }
      return null;
    case MdList(:final items):
      for (final item in items) {
        final found = _inInlines(item, policy);
        if (found != null) return found;
      }
      return null;
    case MdTable(:final header, :final rows):
      for (final cell in [...header, for (final row in rows) ...row]) {
        final found = _inInlines(cell, policy);
        if (found != null) return found;
      }
      return null;
    case MdCodeBlock():
      return null;
  }
}

Uri? _inInlines(List<MdInline> inlines, ChatLinkPolicy policy) {
  for (final inline in inlines) {
    switch (inline) {
      case MdLink(:final target):
        final uri = policy.resolve(target);
        if (uri != null &&
            (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.isNotEmpty) {
          return uri;
        }
      case MdStyled(:final children):
        final found = _inInlines(children, policy);
        if (found != null) return found;
      case MdText():
      case MdCode():
        break;
    }
  }
  return null;
}

/// Every link of [text] allowed by [policy], outside code, with its visible
/// label, in reading order. Repeated links are listed once.
List<(String, Uri)> allowedLinks(String text, ChatLinkPolicy policy) {
  if (text.isEmpty) return const [];
  final found = <(String, Uri)>[];
  final seen = <Uri>{};
  void inlines(List<MdInline> children) {
    for (final inline in children) {
      switch (inline) {
        case MdLink(:final target, :final children):
          final uri = policy.resolve(target);
          if (uri != null && seen.add(uri)) {
            found.add((_plain(children), uri));
          }
        case MdStyled(:final children):
          inlines(children);
        case MdText():
        case MdCode():
          break;
      }
    }
  }

  void visit(MdBlock block) {
    switch (block) {
      case MdParagraph(:final children):
      case MdHeading(:final children):
        inlines(children);
      case MdQuote(:final children):
        children.forEach(visit);
      case MdList(:final items):
        items.forEach(inlines);
      case MdTable(:final header, :final rows):
        for (final cell in [...header, for (final row in rows) ...row]) {
          inlines(cell);
        }
      case MdCodeBlock():
        break;
    }
  }

  MarkdownParser.parseCached(text).forEach(visit);
  return found;
}

String _plain(List<MdInline> inlines) => [
      for (final inline in inlines)
        switch (inline) {
          MdText(:final text) => text,
          MdCode(:final code) => code,
          MdStyled(:final children) => _plain(children),
          MdLink(:final children) => _plain(children),
        },
    ].join();
