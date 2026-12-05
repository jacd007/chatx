@TestOn('vm')
library;

import 'dart:io';

import 'package:chatx/chatx.dart';
import 'package:flutter_test/flutter_test.dart';

const html = '''
<html><head>
<meta property="og:title" content="Local page">
<meta property="og:image" content="/card.png">
</head><body>${'' /* body is never read */}</body></html>
''';

void main() {
  late HttpServer server;
  late Uri base;
  late int requests;

  setUp(() async {
    requests = 0;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}');
    server.listen((request) async {
      requests++;
      final response = request.response;
      switch (request.uri.path) {
        case '/page':
          response.headers.contentType = ContentType.html;
          response.write(html);
        case '/redirect':
          response
            ..statusCode = HttpStatus.found
            ..headers.set(HttpHeaders.locationHeader, '/page');
        case '/loop':
          response
            ..statusCode = HttpStatus.found
            ..headers.set(HttpHeaders.locationHeader, '/loop');
        case '/to-ftp':
          response
            ..statusCode = HttpStatus.found
            ..headers.set(HttpHeaders.locationHeader, 'ftp://example.com/');
        case '/json':
          response.headers.contentType = ContentType.json;
          response.write('{"og:title": "nope"}');
        case '/missing':
          response.statusCode = HttpStatus.notFound;
        case '/slow':
          await Future<void>.delayed(const Duration(seconds: 2));
          response.headers.contentType = ContentType.html;
          response.write(html);
        case '/huge':
          response.headers.contentType = ContentType.html;
          // The title comes after the byte limit.
          response.write('<html><head>${' ' * 4000}'
              '<meta property="og:title" content="Too far"></head>');
      }
      await response.close();
    });
  });

  tearDown(() => server.close(force: true));

  const local = ChatLinkPreviewFetcher(allowPrivateNetworks: true);

  test('is supported on the VM', () {
    expect(ChatLinkPreviewFetcher.isSupported, isTrue);
  });

  test('reads the preview of a page', () async {
    final preview = await local(base.resolve('/page'));
    expect(preview?.title, 'Local page');
    expect(preview?.imageUri, '$base/card.png');
  });

  test('follows redirects and reports the final URL', () async {
    final preview = await local(base.resolve('/redirect'));
    expect(preview?.title, 'Local page');
    expect(preview?.url, '$base/page');
  });

  test('stops after maxRedirects', () async {
    expect(await local(base.resolve('/loop')), isNull);
    expect(requests, local.maxRedirects + 1);
  });

  test('refuses redirects to other schemes', () async {
    expect(await local(base.resolve('/to-ftp')), isNull);
  });

  test('accepts only HTML with status 200', () async {
    expect(await local(base.resolve('/json')), isNull);
    expect(await local(base.resolve('/missing')), isNull);
  });

  test('gives up after the timeout', () async {
    const fetcher = ChatLinkPreviewFetcher(
      allowPrivateNetworks: true,
      timeout: Duration(milliseconds: 300),
    );
    expect(await fetcher(base.resolve('/slow')), isNull);
  });

  test('reads at most maxBytes', () async {
    const fetcher = ChatLinkPreviewFetcher(
      allowPrivateNetworks: true,
      maxBytes: 1000,
    );
    expect(await fetcher(base.resolve('/huge')), isNull);
    expect(await local(base.resolve('/huge')), isNotNull);
  });

  test('refuses private networks by default', () async {
    const fetcher = ChatLinkPreviewFetcher();
    expect(await fetcher(base.resolve('/page')), isNull);
    expect(await fetcher(Uri.parse('http://localhost:${server.port}/page')),
        isNull);
    expect(await fetcher(Uri.parse('http://10.0.0.1/')), isNull);
    expect(await fetcher(Uri.parse('http://192.168.1.1/')), isNull);
    expect(await fetcher(Uri.parse('http://169.254.169.254/')), isNull);
    expect(await fetcher(Uri.parse('http://[::1]/')), isNull);
    expect(requests, 0);
  });

  test('refuses other schemes', () async {
    expect(await local(Uri.parse('ftp://127.0.0.1/')), isNull);
    expect(await local(Uri.parse('file:///etc/hosts')), isNull);
  });
}
