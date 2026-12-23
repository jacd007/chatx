import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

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
    // Site-local fec0::/10, deprecated but still routed by some networks.
    if (raw[0] == 0xFE && (raw[1] & 0xC0) == 0xC0) return true;
    // IPv4-mapped ::ffff:a.b.c.d and IPv4-compatible ::a.b.c.d.
    final zeroPrefix = raw.sublist(0, 10).every((b) => b == 0);
    if (zeroPrefix &&
        ((raw[10] == 0xFF && raw[11] == 0xFF) ||
            (raw[10] == 0 && raw[11] == 0))) {
      return _isPrivateIPv4(raw.sublist(12));
    }
    // NAT64 64:ff9b::/96 carries an IPv4 address in its last 32 bits.
    if (raw[0] == 0x00 &&
        raw[1] == 0x64 &&
        raw[2] == 0xFF &&
        raw[3] == 0x9B &&
        raw.sublist(4, 12).every((b) => b == 0)) {
      return _isPrivateIPv4(raw.sublist(12));
    }
    // Local-use NAT64 64:ff9b:1::/48 only reaches the local network.
    if (raw[0] == 0x00 &&
        raw[1] == 0x64 &&
        raw[2] == 0xFF &&
        raw[3] == 0x9B &&
        raw[4] == 0x00 &&
        raw[5] == 0x01) {
      return true;
    }
    // 6to4 2002::/16 carries an IPv4 address in bits 16 to 47.
    if (raw[0] == 0x20 && raw[1] == 0x02) {
      return _isPrivateIPv4(raw.sublist(2, 6));
    }
    // Teredo 2001::/32 hides the IPv4 address it reaches: refuse it.
    if (raw[0] == 0x20 && raw[1] == 0x01 && raw[2] == 0 && raw[3] == 0) {
      return true;
    }
  }
  return false;
}

/// Whether the fetcher refuses [address], for tests.
@visibleForTesting
bool isPrivateAddressForTest(InternetAddress address) =>
    _isPrivateAddress(address);

bool _isPrivateIPv4(List<int> raw) {
  final a = raw[0];
  final b = raw[1];
  return a == 0 || // 0.0.0.0/8
      a == 10 || // 10.0.0.0/8
      a == 127 || // loopback
      (a == 100 && b >= 64 && b <= 127) || // 100.64.0.0/10
      (a == 169 && b == 254) || // link-local
      (a == 172 && b >= 16 && b <= 31) || // 172.16.0.0/12
      (a == 192 && b == 0 && raw[2] == 0) || // 192.0.0.0/24
      (a == 192 && b == 0 && raw[2] == 2) || // documentation
      (a == 192 && b == 168) || // 192.168.0.0/16
      (a == 198 && (b == 18 || b == 19)) || // 198.18.0.0/15 benchmarking
      (a == 198 && b == 51 && raw[2] == 100) || // documentation
      (a == 203 && b == 0 && raw[2] == 113) || // documentation
      a >= 224; // multicast and reserved
}
