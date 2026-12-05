import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import 'chat_link_preview_options.dart';

/// In-memory cache of resolved link previews.
///
/// Keeps the newest [maxEntries] links, including links without a preview,
/// so they are not asked again. Requests for a link that is already loading
/// share one call to the resolver. Listeners hear about every finished
/// request.
class LinkPreviewCache extends ChangeNotifier {
  /// Creates a cache.
  LinkPreviewCache(this._maxEntries);

  int _maxEntries;
  final LinkedHashMap<String, ChatLinkPreview?> _done = LinkedHashMap();
  final Map<String, Future<ChatLinkPreview?>> _pending = {};
  bool _disposed = false;

  /// Maximum number of links kept.
  int get maxEntries => _maxEntries;
  set maxEntries(int value) {
    _maxEntries = value;
    _evict();
  }

  /// Whether [url] finished loading, with or without a preview.
  bool isResolved(Uri url) => _done.containsKey(url.toString());

  /// Whether [url] is loading.
  bool isLoading(Uri url) => _pending.containsKey(url.toString());

  /// The preview of [url], or `null` when it has none or is not resolved.
  ChatLinkPreview? get(Uri url) {
    final key = url.toString();
    if (!_done.containsKey(key)) return null;
    // Move to the newest position.
    final value = _done.remove(key);
    _done[key] = value;
    return value;
  }

  /// Resolves [url] with [resolver] unless it is cached or loading.
  Future<ChatLinkPreview?> resolve(
    Uri url,
    ChatLinkPreviewResolver resolver,
  ) {
    final key = url.toString();
    if (_done.containsKey(key)) return SynchronousFuture(get(url));
    return _pending[key] ??= _run(key, url, resolver);
  }

  Future<ChatLinkPreview?> _run(
    String key,
    Uri url,
    ChatLinkPreviewResolver resolver,
  ) async {
    ChatLinkPreview? result;
    try {
      result = await resolver(url);
    } catch (_) {
      result = null;
    }
    _pending.removeWhere((pendingKey, _) => pendingKey == key);
    if (_disposed) return result;
    _done[key] = result;
    _evict();
    notifyListeners();
    return result;
  }

  void _evict() {
    while (_done.length > _maxEntries) {
      _done.remove(_done.keys.first);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
