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
