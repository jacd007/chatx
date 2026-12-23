import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import 'fetcher_stub.dart' if (dart.library.io) 'fetcher_io.dart' as impl;

/// A ready-made resolver that downloads a page and reads its Open Graph
/// tags. Pass its [call] method as `ChatLinkPreviewOptions.resolver`.
///
/// ```dart
/// ChatView(
///   linkPreviews: ChatLinkPreviewOptions(
///     resolver: const ChatLinkPreviewFetcher().call,
///   ),
///   // ...
/// )
/// ```
///
/// ## Security and privacy
///
/// This is the only part of chatx that makes network requests, and it is
/// off unless you pass it. **You take responsibility for its use:**
///
/// * Every device that shows a link downloads that page, so each site learns
///   the IP address, the time and the user agent of your users. With
///   `ChatLinkPreviewOptions.resolveIncoming`, that includes links sent by
///   other people, which can be used to track who read a message.
/// * Pages are untrusted input. The fetcher reads at most [maxBytes], stops
///   after [timeout], follows at most [maxRedirects] redirects, accepts only
///   `http` and `https` and HTML responses, and, unless
///   [allowPrivateNetworks] is `true`, refuses hosts on loopback, private
///   and link-local networks. It cannot stop a host whose DNS answer changes
///   between the check and the connection.
/// * Titles, descriptions and image URLs come from the page and can say
///   anything. Images are loaded from the page's servers.
///
/// For production apps, prefer a resolver that asks your backend, which can
/// fetch pages once, cache them, and keep your users' addresses private.
///
/// It does not work on the web, where `dart:io` is missing and browsers
/// block cross-origin requests: there [isSupported] is `false` and every
/// call returns `null`.
@immutable
class ChatLinkPreviewFetcher {
  /// Creates a fetcher.
  const ChatLinkPreviewFetcher({
    this.timeout = const Duration(seconds: 5),
    this.maxBytes = 512 * 1024,
    this.maxRedirects = 3,
    this.userAgent,
    this.headers = const {},
    this.allowPrivateNetworks = false,
  })  : assert(maxBytes > 0),
        assert(maxRedirects >= 0);

  /// Maximum time for the whole request, redirects included.
  final Duration timeout;

  /// Maximum number of bytes read from the page. Reading also stops at the
  /// end of `<head>`.
  final int maxBytes;

  /// Maximum number of redirects to follow. Each target is checked again.
  final int maxRedirects;

  /// `User-Agent` header. Defaults to `chatx-link-preview`.
  final String? userAgent;

  /// Extra request headers, for example `Accept-Language`.
  final Map<String, String> headers;

  /// Whether hosts on loopback, private (10.0.0.0/8, 172.16.0.0/12,
  /// 192.168.0.0/16, 100.64.0.0/10, fc00::/7), link-local and reserved
  /// networks are allowed, including IPv6 addresses that embed one of them
  /// (IPv4-mapped and IPv4-compatible, NAT64, 6to4) and Teredo. Keep it `false` unless you need local servers, for example in
  /// tests.
  final bool allowPrivateNetworks;

  /// Whether this platform can fetch pages. `false` on the web.
  static bool get isSupported => impl.fetcherSupported;

  static bool _warned = false;

  /// Downloads [url] and returns its preview, or `null` when the page has
  /// none, is not allowed, or cannot be read.
  Future<ChatLinkPreview?> call(Uri url) async {
    if (kDebugMode && !_warned) {
      _warned = true;
      debugPrint(
        'chatx: ChatLinkPreviewFetcher downloads every previewed link on the '
        "user's device, which shows their IP address to those sites. See "
        'the "Security and privacy" section of its documentation.',
      );
    }
    try {
      return await impl.fetchLinkPreview(url, this);
    } catch (_) {
      return null;
    }
  }
}
