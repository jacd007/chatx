import '../material.dart';
import '../models/chat_message.dart';
import '../widgets/chat_builders.dart';

/// Returns the preview of [url], or `null` when there is none.
///
/// Fetch it from your backend, use a package, or pass a
/// `ChatLinkPreviewFetcher`. Errors are caught and treated as `null`.
typedef ChatLinkPreviewResolver = Future<ChatLinkPreview?> Function(Uri url);

/// Called once per message when `ChatView` resolves a preview for it, so you
/// can store it in your backend.
typedef ChatLinkPreviewResolvedCallback = void Function(
  ChatMessage message,
  ChatLinkPreview preview,
);

/// Replaces the link preview card.
///
/// [details] is `null` for the preview above the input.
typedef ChatLinkPreviewBuilder = Widget Function(
  BuildContext context,
  ChatLinkPreview preview,
  ChatMessageDetails? details,
);

/// How the link preview card arranges its image.
enum ChatLinkPreviewLayout {
  /// [large] when the image is wide (width / height of at least 1.3) and
  /// [compact] otherwise, including when its size is unknown.
  auto,

  /// Small square thumbnail beside the text.
  compact,

  /// Wide image under the text.
  large,

  /// No image.
  textOnly,
}

/// Look of the link preview card.
///
/// Fields left `null` use the colors and text styles of the bubble.
@immutable
class ChatLinkPreviewStyle {
  /// Creates a link preview style.
  const ChatLinkPreviewStyle({
    this.layout = ChatLinkPreviewLayout.large,
    this.backgroundColor,
    this.accentColor,
    this.borderRadius,
    this.siteStyle,
    this.titleStyle,
    this.descriptionStyle,
    this.showFavicon = true,
    this.hideUrlWhenAlone = false,
  });

  /// How the card arranges its image. Defaults to
  /// [ChatLinkPreviewLayout.large], the look of earlier versions.
  final ChatLinkPreviewLayout layout;

  /// Card background. Defaults to the bubble text color at 8% opacity.
  final Color? backgroundColor;

  /// Color of the side bar and the site name.
  final Color? accentColor;

  /// Corner radius of the card. Defaults to 12.
  final double? borderRadius;

  /// Merged on top of the site name style.
  final TextStyle? siteStyle;

  /// Merged on top of the title style.
  final TextStyle? titleStyle;

  /// Merged on top of the description style.
  final TextStyle? descriptionStyle;

  /// Whether to show `ChatLinkPreview.faviconUri` next to the site name.
  final bool showFavicon;

  /// When the text of a message is only the link, hide the text and show
  /// just the card.
  final bool hideUrlWhenAlone;

  /// The layout to use for [preview], with [ChatLinkPreviewLayout.auto]
  /// resolved.
  ChatLinkPreviewLayout layoutFor(ChatLinkPreview preview) {
    if (preview.imageUri == null) return ChatLinkPreviewLayout.textOnly;
    if (layout != ChatLinkPreviewLayout.auto) return layout;
    final width = preview.imageWidth;
    final height = preview.imageHeight;
    if (width == null || height == null || height <= 0) {
      return ChatLinkPreviewLayout.compact;
    }
    return width / height >= 1.3
        ? ChatLinkPreviewLayout.large
        : ChatLinkPreviewLayout.compact;
  }

  /// Returns a copy with the given fields replaced.
  ChatLinkPreviewStyle copyWith({
    ChatLinkPreviewLayout? layout,
    Color? backgroundColor,
    Color? accentColor,
    double? borderRadius,
    TextStyle? siteStyle,
    TextStyle? titleStyle,
    TextStyle? descriptionStyle,
    bool? showFavicon,
    bool? hideUrlWhenAlone,
  }) {
    return ChatLinkPreviewStyle(
      layout: layout ?? this.layout,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      accentColor: accentColor ?? this.accentColor,
      borderRadius: borderRadius ?? this.borderRadius,
      siteStyle: siteStyle ?? this.siteStyle,
      titleStyle: titleStyle ?? this.titleStyle,
      descriptionStyle: descriptionStyle ?? this.descriptionStyle,
      showFavicon: showFavicon ?? this.showFavicon,
      hideUrlWhenAlone: hideUrlWhenAlone ?? this.hideUrlWhenAlone,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatLinkPreviewStyle &&
          other.layout == layout &&
          other.backgroundColor == backgroundColor &&
          other.accentColor == accentColor &&
          other.borderRadius == borderRadius &&
          other.siteStyle == siteStyle &&
          other.titleStyle == titleStyle &&
          other.descriptionStyle == descriptionStyle &&
          other.showFavicon == showFavicon &&
          other.hideUrlWhenAlone == hideUrlWhenAlone;

  @override
  int get hashCode => Object.hash(
        layout,
        backgroundColor,
        accentColor,
        borderRadius,
        siteStyle,
        titleStyle,
        descriptionStyle,
        showFavicon,
        hideUrlWhenAlone,
      );
}

/// Automatic link previews of a `ChatView`.
///
/// Without options (the default), only previews that your app sets on
/// messages are shown, as in earlier versions. With a [resolver], `ChatView`
/// looks for the first `http` or `https` link of each message (allowed by
/// `ChatView.linkPolicy`, and not inside code), asks the resolver for its
/// preview, and shows a card. A preview already set on the message always
/// wins.
///
/// ```dart
/// ChatView(
///   linkPreviews: ChatLinkPreviewOptions(
///     resolver: (url) => myBackend.preview(url),
///     onResolved: (message, preview) =>
///         myBackend.savePreview(message.id, preview),
///   ),
///   // ...
/// )
/// ```
///
/// Resolving previews of received messages on the device tells each site
/// the IP address of the reader. Prefer a resolver that asks your backend,
/// or set [resolveIncoming] to `false`.
@immutable
class ChatLinkPreviewOptions {
  /// Creates link preview options.
  const ChatLinkPreviewOptions({
    this.resolver,
    this.resolveIncoming = true,
    this.showInComposer = true,
    this.style = const ChatLinkPreviewStyle(),
    this.onResolved,
    this.cacheSize = 200,
    this.builder,
    this.composerDebounce = const Duration(milliseconds: 500),
  }) : assert(cacheSize > 0);

  /// Returns previews for links. When `null`, nothing is resolved and only
  /// previews set on messages are shown.
  final ChatLinkPreviewResolver? resolver;

  /// Whether to resolve previews of messages by other users. Messages by the
  /// current user are always resolved.
  final bool resolveIncoming;

  /// Whether to show a preview above the input while the user types a link.
  /// The user can close it. It reaches `onSend` as
  /// `OutgoingText.linkPreview`.
  final bool showInComposer;

  /// Look of the cards.
  final ChatLinkPreviewStyle style;

  /// Called once per message when a preview is resolved for it.
  final ChatLinkPreviewResolvedCallback? onResolved;

  /// How many links the in-memory cache keeps, including links without a
  /// preview. The cache lives as long as the `ChatView` state: changing the
  /// [resolver] does not clear it.
  final int cacheSize;

  /// Replaces the card.
  final ChatLinkPreviewBuilder? builder;

  /// How long the input waits after the last keystroke before it resolves
  /// a link.
  final Duration composerDebounce;
}
