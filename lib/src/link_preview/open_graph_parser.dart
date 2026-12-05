import '../models/chat_message.dart';
import '../utils/chat_text_sanitizer.dart';

/// Reads Open Graph, Twitter card and plain HTML metadata from the `<head>`
/// of a page.
///
/// It is a tolerant scanner, not a full HTML parser: it reads `<meta>`,
/// `<link>` and `<title>` tags and ignores everything else. Relative image
/// and icon URLs are resolved against [pageUrl], and only `http` and `https`
/// ones are kept. Text is decoded, collapsed and stripped of invisible
/// characters.
///
/// Returns `null` when the page has no title, description or image.
ChatLinkPreview? parseOpenGraph(String html, Uri pageUrl) {
  final headEnd = html.toLowerCase().indexOf('</head>');
  final head = headEnd < 0 ? html : html.substring(0, headEnd);

  final meta = <String, String>{};
  for (final match in _metaTag.allMatches(head)) {
    final attributes = _attributes(match.group(1)!);
    final key = (attributes['property'] ?? attributes['name'])?.toLowerCase();
    final content = attributes['content'];
    if (key == null || content == null) continue;
    // The first value wins, as in most crawlers.
    meta.putIfAbsent(key, () => content);
  }

  String? icon;
  for (final match in _linkTag.allMatches(head)) {
    final attributes = _attributes(match.group(1)!);
    final rel = attributes['rel']?.toLowerCase().split(RegExp(r'\s+')) ?? [];
    final href = attributes['href'];
    if (href == null) continue;
    if (rel.contains('icon') || rel.contains('apple-touch-icon')) {
      icon ??= href;
    }
  }

  final titleTag = _titleTag.firstMatch(head)?.group(1);

  String? text(List<String> keys, {int max = 300}) {
    for (final key in keys) {
      final value = meta[key];
      if (value != null) {
        final clean = _cleanText(value, max);
        if (clean.isNotEmpty) return clean;
      }
    }
    return null;
  }

  final title = text(['og:title', 'twitter:title']) ??
      (titleTag == null ? null : _nonEmpty(_cleanText(titleTag, 300)));
  final description = text(
    ['og:description', 'twitter:description', 'description'],
    max: 500,
  );
  final image = _absolute(
    meta['og:image:secure_url'] ??
        meta['og:image:url'] ??
        meta['og:image'] ??
        meta['twitter:image'] ??
        meta['twitter:image:src'],
    pageUrl,
  );
  if (title == null && description == null && image == null) return null;

  final type = meta['og:type']?.toLowerCase() ?? '';
  final isVideo = type.startsWith('video') ||
      meta['twitter:card']?.toLowerCase() == 'player' ||
      meta.containsKey('og:video') ||
      meta.containsKey('og:video:url');

  return ChatLinkPreview(
    url: pageUrl.toString(),
    title: title,
    description: description,
    imageUri: image,
    siteName: text(['og:site_name', 'application-name'], max: 80),
    faviconUri: _absolute(icon, pageUrl) ??
        Uri(
          scheme: pageUrl.scheme,
          host: pageUrl.host,
          port: pageUrl.hasPort ? pageUrl.port : null,
          path: '/favicon.ico',
        ).toString(),
    imageWidth: double.tryParse(meta['og:image:width'] ?? ''),
    imageHeight: double.tryParse(meta['og:image:height'] ?? ''),
    isVideo: isVideo,
  );
}

final RegExp _metaTag = RegExp(r'<meta\b([^>]*)>', caseSensitive: false);
final RegExp _linkTag = RegExp(r'<link\b([^>]*)>', caseSensitive: false);
final RegExp _titleTag =
    RegExp(r'<title\b[^>]*>([\s\S]*?)</title>', caseSensitive: false);
final RegExp _attribute = RegExp(
  r'''([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))''',
);

Map<String, String> _attributes(String source) {
  final result = <String, String>{};
  for (final match in _attribute.allMatches(source)) {
    final name = match.group(1)!.toLowerCase();
    final value = match.group(2) ?? match.group(3) ?? match.group(4) ?? '';
    result.putIfAbsent(name, () => _decodeEntities(value));
  }
  return result;
}

String? _nonEmpty(String value) => value.isEmpty ? null : value;

String _cleanText(String value, int max) {
  var text = ChatTextSanitizer.strip(_decodeEntities(value))
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (text.length > max) text = '${text.substring(0, max - 1).trimRight()}…';
  return text;
}

String? _absolute(String? raw, Uri base) {
  if (raw == null) return null;
  final value = raw.trim();
  if (value.isEmpty || value.length > 2048) return null;
  final Uri resolved;
  try {
    resolved = base.resolve(value);
  } on FormatException {
    return null;
  }
  final scheme = resolved.scheme.toLowerCase();
  if ((scheme != 'http' && scheme != 'https') || resolved.host.isEmpty) {
    return null;
  }
  return resolved.toString();
}

const Map<String, String> _namedEntities = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'ndash': '–',
  'mdash': '—',
  'hellip': '…',
  'laquo': '«',
  'raquo': '»',
  'copy': '©',
  'reg': '®',
  'trade': '™',
};

final RegExp _entity =
    RegExp(r'&(#[xX][0-9a-fA-F]{1,6}|#[0-9]{1,7}|[a-zA-Z]{2,8});');

String _decodeEntities(String value) {
  if (!value.contains('&')) return value;
  return value.replaceAllMapped(_entity, (match) {
    final body = match.group(1)!;
    if (body.startsWith('#')) {
      final hex = body.length > 1 && (body[1] == 'x' || body[1] == 'X');
      final code = int.tryParse(
        hex ? body.substring(2) : body.substring(1),
        radix: hex ? 16 : 10,
      );
      if (code == null || code <= 0 || code > 0x10FFFF) return match[0]!;
      if (code >= 0xD800 && code <= 0xDFFF) return match[0]!;
      return String.fromCharCode(code);
    }
    return _namedEntities[body.toLowerCase()] ?? match[0]!;
  });
}
