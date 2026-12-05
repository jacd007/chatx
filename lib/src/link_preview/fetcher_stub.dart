import '../models/chat_message.dart';
import 'chat_link_preview_fetcher.dart';

/// Platforms without `dart:io` cannot fetch pages.
const bool fetcherSupported = false;

/// Always `null` on platforms without `dart:io`.
Future<ChatLinkPreview?> fetchLinkPreview(
  Uri url,
  ChatLinkPreviewFetcher config,
) async =>
    null;
