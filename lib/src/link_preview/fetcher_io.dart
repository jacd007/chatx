import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/chat_message.dart';
import 'chat_link_preview_fetcher.dart';
import 'open_graph_parser.dart';

/// `dart:io` platforms can fetch pages.
const bool fetcherSupported = true;

/// Downloads [url] with the limits of [config] and parses its head.
Future<ChatLinkPreview?> fetchLinkPreview(
  Uri url,
  ChatLinkPreviewFetcher config,
) async {
  final client = HttpClient()
    ..connectionTimeout = config.timeout
    ..autoUncompress = true
    ..userAgent = config.userAgent ?? 'chatx-link-preview';
  try {
    return await _fetch(client, url, config).timeout(config.timeout);
  } finally {
    client.close(force: true);
  }
}

Future<ChatLinkPreview?> _fetch(
  HttpClient client,
  Uri url,
  ChatLinkPreviewFetcher config,
) async {
  var current = url;
  for (var hop = 0; hop <= config.maxRedirects; hop++) {
    final scheme = current.scheme.toLowerCase();
    if ((scheme != 'http' && scheme != 'https') || current.host.isEmpty) {
      return null;
    }
    if (!config.allowPrivateNetworks && await _isPrivateHost(current.host)) {
      return null;
    }

    final request = await client.getUrl(current);
    request
      ..followRedirects = false
      ..headers.set(
        HttpHeaders.acceptHeader,
        'text/html,application/xhtml+xml;q=0.9,*/*;q=0.1',
      );
    config.headers.forEach(request.headers.set);
    final response = await request.close();

    if (response.isRedirect) {
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      if (location == null) return null;
      current = current.resolve(location);
      continue;
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      return null;
    }
    final mime = response.headers.contentType?.mimeType.toLowerCase();
    if (mime != 'text/html' && mime != 'application/xhtml+xml') {
      await response.drain<void>();
      return null;
    }

    final bytes = await _readHead(response, config.maxBytes);
    final charset = response.headers.contentType?.charset?.toLowerCase();
    final html = charset == 'iso-8859-1' || charset == 'latin1'
        ? latin1.decode(bytes, allowInvalid: true)
        : utf8.decode(bytes, allowMalformed: true);
    return parseOpenGraph(html, current);
  }
  return null;
}

/// Reads at most [maxBytes], stopping early at `</head>`.
Future<Uint8List> _readHead(Stream<List<int>> stream, int maxBytes) {
  final completer = Completer<Uint8List>();
  final buffer = BytesBuilder(copy: false);
  // Lowercase ASCII bytes of "</head>".
  const end = [0x3C, 0x2F, 0x68, 0x65, 0x61, 0x64, 0x3E];
  var matched = 0;
  late final StreamSubscription<List<int>> subscription;

  void finish() {
    if (completer.isCompleted) return;
    subscription.cancel();
    completer.complete(buffer.takeBytes());
  }

  subscription = stream.listen(
    (chunk) {
      final room = maxBytes - buffer.length;
      final part = chunk.length > room ? chunk.sublist(0, room) : chunk;
      buffer.add(part);
      for (final byte in part) {
        final lower = byte >= 0x41 && byte <= 0x5A ? byte + 0x20 : byte;
        matched =
            lower == end[matched] ? matched + 1 : (lower == end[0] ? 1 : 0);
        if (matched == end.length) return finish();
      }
      if (buffer.length >= maxBytes) finish();
    },
    onDone: finish,
    onError: (Object error, StackTrace stack) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    },
    cancelOnError: true,
  );
  return completer.future;
}

Future<bool> _isPrivateHost(String host) async {
  final literal = InternetAddress.tryParse(host);
  final List<InternetAddress> addresses;
  if (literal != null) {
    addresses = [literal];
  } else {
    if (host.toLowerCase() == 'localhost' ||
        host.toLowerCase().endsWith('.localhost')) {
      return true;
    }
    addresses = await InternetAddress.lookup(host);
  }
  // A host that resolves to nothing cannot be checked: refuse it.
  return addresses.isEmpty || addresses.any(_isPrivateAddress);
}

bool _isPrivateAddress(InternetAddress address) {
  if (address.isLoopback || address.isLinkLocal || address.isMulticast) {
    return true;
  }
  final raw = address.rawAddress;
  if (address.type == InternetAddressType.IPv4) {
    return _isPrivateIPv4(raw);
  }
  if (address.type == InternetAddressType.IPv6) {
    // Unspecified address ::.
    if (raw.every((b) => b == 0)) return true;
    // Unique local fc00::/7.
    if ((raw[0] & 0xFE) == 0xFC) return true;
    // IPv4-mapped ::ffff:a.b.c.d.
    final mapped = raw.sublist(0, 10).every((b) => b == 0) &&
        raw[10] == 0xFF &&
        raw[11] == 0xFF;
    if (mapped) return _isPrivateIPv4(raw.sublist(12));
  }
  return false;
}

bool _isPrivateIPv4(List<int> raw) {
  final a = raw[0];
  final b = raw[1];
  return a == 0 || // 0.0.0.0/8
      a == 10 || // 10.0.0.0/8
      a == 127 || // loopback
      (a == 100 && b >= 64 && b <= 127) || // 100.64.0.0/10
      (a == 169 && b == 254) || // link-local
      (a == 172 && b >= 16 && b <= 31) || // 172.16.0.0/12
      (a == 192 && b == 168) || // 192.168.0.0/16
      a >= 224; // multicast and reserved
}
