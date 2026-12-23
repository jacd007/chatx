import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../chat_scope.dart';
import '../controller/chat_controller.dart';
import '../controller/chat_search_controller.dart';
import '../emoji/chat_emoji_picker.dart';
import '../l10n/chat_localizations.dart';
import '../link_preview/chat_link_preview_options.dart';
import '../link_preview/link_extractor.dart';
import '../link_preview/link_preview_cache.dart';
import '../markdown/chat_link_policy.dart';
import '../markdown/chat_text.dart';
import '../markdown/markdown_parser.dart';
import '../material.dart';
import '../models/chat_message.dart';
import '../models/chat_outgoing.dart';
import '../models/chat_reaction.dart';
import '../models/chat_user.dart';
import '../models/message_status.dart';
import '../models/voice_playback.dart';
import '../theme/chat_bubble_border.dart';
import '../theme/chat_theme.dart';
import '../utils/chat_text_sanitizer.dart';
import '../utils/display_name.dart';
import '../utils/emoji.dart';
import '../utils/punycode.dart';
import 'chat_avatar.dart';
import 'chat_builders.dart';
import 'chat_header.dart';
import 'chat_input.dart';
import 'chat_people.dart';
import 'chat_slide_bubble.dart';
import 'chat_view_options.dart';
import 'message_status_icon.dart';
import 'typing_indicator.dart';

part 'chat_view/ai_and_moderation.dart';
part 'chat_view/composer_banner.dart';
part 'chat_view/content_cards.dart';
part 'chat_view/conversation_chrome.dart';
part 'chat_view/conversation_extras.dart';
part 'chat_view/decorations.dart';
part 'chat_view/link_previews.dart';
part 'chat_view/message_menu.dart';
part 'chat_view/message_row.dart';
part 'chat_view/power_content.dart';
part 'chat_view/rich_content.dart';
part 'chat_view/survey.dart';
part 'chat_view/swipe_bubble.dart';
part 'chat_view/swipe_to_action.dart';

/// A complete conversation screen: message list plus input bar.
///
/// ```dart
/// final controller = ChatController();
///
/// ChatView(
///   controller: controller,
///   currentUser: me,
///   onSend: (outgoing) {
///     if (outgoing case OutgoingText(:final text, :final replyTo)) {
///       controller.insert(TextMessage(
///         id: uuid(),
///         author: me,
///         createdAt: DateTime.now(),
///         text: text,
///         replyToId: replyTo?.id,
///         status: MessageStatus.sending,
///       ));
///       // Send the message to your backend here.
///     }
///   },
/// )
/// ```
///
/// [ChatView] does not include a `Scaffold`. Place it in one (or any
/// widget that gives it bounded height) so the input bar moves above the
/// keyboard.
///
/// Every visual piece can be replaced with a builder, and colors, shapes and
/// text styles come from [ChatTheme].
class ChatView extends StatefulWidget {
  /// Creates a conversation view.
  const ChatView({
    super.key,
    required this.controller,
    required this.currentUser,
    required this.onSend,
    this.sendFeatures = const {},
    this.onDeleteMessage,
    this.confirmDelete,
    this.onReactionSelected,
    this.reactionEmojis = defaultReactionEmojis,
    this.onLoadMore,
    this.loadMoreThreshold = 400,
    this.onMessageTap,
    this.onMessageLongPress,
    this.messageActionsBuilder,
    this.messageMenuStyle = ChatMessageMenuStyle.bottomSheet,
    this.messageMenuTrigger = ChatMessageMenuTrigger.longPress,
    this.swipeAction = const ChatSwipeAction.reply(),
    this.swipeActions,
    this.slideBubble,
    this.linkPreviews,
    this.onRetry,
    this.onLinkTap,
    this.linkPolicy = const ChatLinkPolicy(),
    this.onCopyText,
    this.onAvatarTap,
    this.onTypingChanged,
    this.firstUnreadMessageId,
    this.theme,
    this.localizations,
    this.scrollController,
    this.showAvatars = true,
    this.showUserNames = true,
    this.showDateSeparators = true,
    this.enableMarkdown = true,
    this.maxMarkdownLength = 100000,
    String Function(String text)? textSanitizer,
    this.enableJumboEmoji = true,
    this.groupingInterval = const Duration(minutes: 5),
    this.inputEnabled = true,
    this.inputMaxLength,
    this.mentionableUsers = const [],
    this.onMentionTap,
    this.onPinMessage,
    this.searchController,
    this.enableSelection = true,
    this.selectionActionsBuilder,
    this.showFloatingDate = true,
    this.onThreadTap,
    this.threadRoot,
    this.onForwardMessages,
    this.showReadReceipts = true,
    this.enableEmojiPicker = true,
    this.stickerPacks = const [],
    this.onSaveMessage,
    this.onAttach,
    this.connectionState = ChatConnectionState.online,
    this.onSendQueued,
    this.showHoverActions = true,
    this.builders = const ChatBuilders(),
    this.ai = const ChatAiOptions(),
    this.moderation = const ChatModerationOptions(),
    this.media = const ChatMediaOptions(),
    this.contentCallbacks = const ChatContentCallbacks(),
  }) : textSanitizer = textSanitizer ?? ChatTextSanitizer.stripOverrides;

  /// Reactions offered in the message menu by default.
  static const List<String> defaultReactionEmojis = [
    '👍',
    '❤️',
    '😂',
    '😮',
    '😢',
    '🙏',
  ];

  /// Source of messages, typing state, replies and edits.
  final ChatController controller;

  /// The user of this device. Their messages are shown as outgoing.
  final ChatUser currentUser;

  /// Called with everything the user sends from the input bar: text,
  /// prompts, quick replies and, when enabled in [sendFeatures], edits,
  /// attachments, stickers and scheduled messages.
  ///
  /// chatx does not add the message to [controller] for you. Insert it
  /// yourself (usually with [MessageStatus.sending] and
  /// `replyToId: outgoing.replyTo?.id`) for an optimistic UI. The reply
  /// banner closes automatically.
  final ChatOutgoingCallback onSend;

  /// The features [onSend] handles beyond plain text. Each one shows its
  /// part of the UI, such as the "Edit" action or the attachment tray.
  final Set<ChatSendFeature> sendFeatures;

  /// Called when the user chooses "Delete". When set, the menu offers it on
  /// the current user's messages.
  final ValueChanged<ChatMessage>? onDeleteMessage;

  /// Asked before [onDeleteMessage] and
  /// `ChatModerationOptions.onDeleteForEveryone` run, with `forEveryone`
  /// telling which one. Return `true` to delete.
  ///
  /// chatx has no dialog of its own: show yours here. Deleting for
  /// everyone cannot be undone, so confirming it is recommended. A
  /// selection of messages is asked about once, with its first message.
  /// When `null`, messages are deleted right away.
  final ChatDeleteConfirmation? confirmDelete;

  /// Called when the user picks a reaction in the menu or taps a reaction
  /// chip. When set, the menu shows [reactionEmojis] and chips are tappable.
  ///
  /// Typically calls [ChatController.toggleReaction] and your backend.
  final ChatReactionCallback? onReactionSelected;

  /// Quick reactions shown in the message menu.
  final List<String> reactionEmojis;

  /// Loads older messages when the user scrolls near the top.
  ///
  /// Insert the loaded messages with [ChatController.insertAll] and return
  /// whether even older messages exist. If the future throws, a retry button
  /// is shown and the error is reported to [FlutterError.onError].
  final Future<bool> Function()? onLoadMore;

  /// Distance from the top, in logical pixels, at which [onLoadMore] runs.
  final double loadMoreThreshold;

  /// Called when a message bubble is tapped, unless [messageMenuTrigger] is
  /// [ChatMessageMenuTrigger.tap].
  final ValueChanged<ChatMessage>? onMessageTap;

  /// Called on long press. When set, replaces the built-in menu for long
  /// presses.
  final ValueChanged<ChatMessage>? onMessageLongPress;

  /// Customizes the menu entries. See [ChatMessageActionsBuilder].
  final ChatMessageActionsBuilder? messageActionsBuilder;

  /// Whether the menu is a bottom sheet or a popup anchored to the bubble.
  final ChatMessageMenuStyle messageMenuStyle;

  /// Whether a tap or a long press opens the menu.
  final ChatMessageMenuTrigger messageMenuTrigger;

  /// What happens when the user swipes a bubble sideways. Defaults to
  /// swipe-to-reply. Set to `null` to disable swiping.
  final ChatSwipeAction? swipeAction;

  /// Two-way swipe on the bubble, with one action for each direction. When
  /// set, it replaces [swipeAction]. See [ChatSwipeActions].
  final ChatSwipeActions? swipeActions;

  /// Turns on the slide bubble design for every message. When `null`, the
  /// default bubbles are used. See [ChatSlideBubbleStyle].
  final ChatSlideBubbleStyle? slideBubble;

  /// Automatic link previews: a resolver, the composer preview, the card
  /// style and a cache. When `null`, only previews set on messages are
  /// shown. See [ChatLinkPreviewOptions].
  final ChatLinkPreviewOptions? linkPreviews;

  /// Called when the user taps "retry" on a message with
  /// [MessageStatus.failed]. When `null`, no retry button is shown.
  final ValueChanged<ChatMessage>? onRetry;

  /// Called when the user taps a link allowed by [linkPolicy].
  ///
  /// chatx has no dependencies, so it does not open links itself. Use, for
  /// example, the `url_launcher` package here. When `null`, links are styled
  /// but not tappable.
  final ValueChanged<Uri>? onLinkTap;

  /// Which links are tappable. Defaults to `http`, `https` and `mailto`.
  final ChatLinkPolicy linkPolicy;

  /// Called instead of writing to the clipboard when the user copies text:
  /// the "Copy" menu entry, the selection bar, the copy button of AI answers
  /// and code blocks. Use it to mark copied text as sensitive or to clear
  /// the clipboard later. When `null`, the text goes to the clipboard.
  final ValueChanged<String>? onCopyText;

  /// Called when the avatar of another user is tapped, for example to open
  /// `ChatUserProfile.show`.
  final ValueChanged<ChatUser>? onAvatarTap;

  /// Reports whether the current user is typing. Forward it to your backend
  /// to show a typing indicator to other participants.
  final ValueChanged<bool>? onTypingChanged;

  /// ID of the oldest message the user has not read. Shows a "New messages"
  /// separator above it and scrolls there when the view opens.
  final String? firstUnreadMessageId;

  /// Visual overrides for this view. Merged on top of the [ChatTheme]
  /// extension of the ambient [ThemeData].
  final ChatTheme? theme;

  /// Strings. Defaults to the built-in strings for the ambient locale.
  final ChatLocalizations? localizations;

  /// Controller of the message list. The list is reversed, so offset `0` is
  /// the newest message.
  final ScrollController? scrollController;

  /// Whether to show avatars next to messages of other users.
  final bool showAvatars;

  /// Whether to show author names above groups of other users' messages.
  final bool showUserNames;

  /// Whether to show day labels between messages of different days.
  final bool showDateSeparators;

  /// Whether to render markdown in [TextMessage]s. Links are always detected.
  final bool enableMarkdown;

  /// Longest text, in UTF-16 code units, whose markdown is rendered. Longer
  /// texts are shown as plain text, so a huge message stays cheap to lay
  /// out. The default, 100000, fits the longest AI answers.
  final int maxMarkdownLength;

  /// Transforms the text of messages and captions before it is shown, for
  /// example to remove characters that can disguise links and file names.
  ///
  /// Defaults to [ChatTextSanitizer.stripOverrides], which removes the
  /// bidirectional overrides that make `invoice\u202Efdp.exe` read as
  /// `invoiceexe.pdf`, and keeps the marks Arabic and Hebrew need. Pass
  /// [ChatTextSanitizer.strip] to also remove zero-width characters and
  /// isolates.
  ///
  /// It only changes what is displayed: the messages in [controller], and
  /// what the user copies, stay as they are. `null` means the default, so a
  /// wrapper that forwards an optional value keeps the protection; to show
  /// text exactly as sent, pass [ChatTextSanitizer.none].
  final String Function(String text) textSanitizer;

  /// Whether messages with only one to three emoji are shown large, without
  /// a bubble.
  final bool enableJumboEmoji;

  /// Consecutive messages of one author closer than this are grouped.
  final Duration groupingInterval;

  /// Whether the default input bar accepts text.
  final bool inputEnabled;

  /// Maximum number of characters the default input bar accepts. See
  /// [ChatInput.maxLength]. When `null`, the length is unlimited.
  final int? inputMaxLength;

  /// Users that can be mentioned. Typing `@` in the input suggests them, and
  /// `@Name` in messages is highlighted.
  final List<ChatUser> mentionableUsers;

  /// Called when the user taps a mention in a message.
  final ValueChanged<ChatUser>? onMentionTap;

  /// Called when the user picks "Pin" or "Unpin" in the menu. When set, the
  /// menu offers those entries. Update [ChatController.pin] and your backend.
  final ChatPinCallback? onPinMessage;

  /// Highlights search matches and follows the current result. See
  /// [ChatSearchController] and `ChatSearchBar`.
  final ChatSearchController? searchController;

  /// Whether the menu offers "Select" to enter multi-selection mode.
  final bool enableSelection;

  /// Customizes the buttons of the selection bar.
  final ChatSelectionActionsBuilder? selectionActionsBuilder;

  /// Whether a date chip floats at the top while scrolling.
  final bool showFloatingDate;

  /// Called when the user taps the thread summary of a message. Open a
  /// screen with another [ChatView] and [threadRoot] set.
  final ValueChanged<ChatMessage>? onThreadTap;

  /// When this view shows a thread, the message that started it. It is
  /// shown at the top, followed by the reply count.
  final ChatMessage? threadRoot;

  /// Called when the user forwards messages from the menu or the selection
  /// bar. Let the user pick a destination here. When set, "Forward" is
  /// offered.
  final ValueChanged<List<ChatMessage>>? onForwardMessages;

  /// Whether to show "Seen by" avatars under the newest outgoing message
  /// and the "Info" menu entry. Uses [ChatMessage.receipts].
  final bool showReadReceipts;

  /// Whether the input has an emoji button and reactions offer the full
  /// emoji picker.
  final bool enableEmojiPicker;

  /// Sticker packs shown as tabs in the emoji picker. Requires
  /// [ChatSendFeature.stickers] in [sendFeatures].
  final List<ChatStickerPack> stickerPacks;

  /// Called when the user saves or unsaves a message. Usually calls
  /// [ChatController.toggleSaved].
  final void Function(ChatMessage message, bool saved)? onSaveMessage;

  /// When set, the input shows an attach button that calls this. Open your
  /// file picker and add the files with `controller.composer.addAttachments`.
  final VoidCallback? onAttach;

  /// Network state. Anything but [ChatConnectionState.online] shows a banner
  /// at the top of the list.
  final ChatConnectionState connectionState;

  /// Called with the messages whose status is `MessageStatus.queued` when
  /// [connectionState] changes back to online. Send them here.
  final ValueChanged<List<ChatMessage>>? onSendQueued;

  /// Whether a mouse hovering a message shows Reply, React and More
  /// buttons next to it.
  final bool showHoverActions;

  /// Builders that replace pieces of the default UI.
  final ChatBuilders builders;

  /// Controls for AI assistant answers in this view.
  final ChatAiOptions ai;

  /// Moderation tools: read-only channels, slow mode, reports, blocks and the
  /// word filter.
  final ChatModerationOptions moderation;

  /// Callbacks of images, files, video and voice notes in this view.
  final ChatMediaOptions media;

  /// Callbacks of the rich content this view renders: polls, surveys, bot
  /// buttons, quick replies, locations, events, contacts, checklists, products,
  /// payments and calls.
  final ChatContentCallbacks contentCallbacks;

  @override
  State<ChatView> createState() => _ChatViewState();
}

/// Controllers whose queued messages were handed out during this frame.
final Expando<bool> _flushingQueued = Expando('chatx queued flush');

class _ChatViewState extends State<ChatView> {
  static const double _scrollButtonOffset = 240;

  ScrollController? _ownScrollController;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'chatx input');
  final ValueNotifier<bool> _showScrollButton = ValueNotifier(false);
  final ValueNotifier<int> _unreadCount = ValueNotifier(0);
  final ValueNotifier<String?> _highlightedId = ValueNotifier(null);

  /// The message whose menu is open. Its bubble hides while the menu shows
  /// a lifted copy.
  final ValueNotifier<String?> _menuMessageId = ValueNotifier(null);
  Timer? _highlightTimer;

  /// Contexts of the message rows currently built, used to jump to them.
  final Map<String, BuildContext> _rowContexts = {};

  // The list is split at an anchor message. Messages up to the anchor live
  // in the center sliver and grow upward; messages that arrive later live
  // in a sliver below it and grow downward, so they never push the content
  // the user is reading.
  String? _anchorId;
  final Key _centerKey = UniqueKey();
  List<_Entry> _entries = const [];
  Map<Key, int> _indexByKey = const {};
  List<_Entry> _newerEntries = const [_TypingEntry()];
  Map<Key, int> _newerIndexByKey = const {};
  bool _atBottom = true;

  /// Programmatic scrolls in progress, such as jumping to a message. The
  /// list does not stick to the bottom meanwhile.
  int _scrollingTo = 0;
  // State of the last full rebuild, to take the cheap path when messages
  // were only appended.
  int _builtRevision = -1;
  int _builtAnchorIndex = -1;
  ChatController? _builtFor;
  final Set<String> _knownIds = {};
  final Set<String> _animatedIds = {};
  String? _newestId;
  ChatMessage? _editingMessage;
  String _draftBeforeEdit = '';
  String? _lastOutgoingId;

  bool _loadingMore = false;
  bool _hasMore = true;
  bool _loadFailed = false;
  // Increments when paging restarts, so a page requested for a previous
  // controller or conversation does not change the state of this one.
  int _loadGeneration = 0;
  int _conversationRevision = 0;

  StreamSubscription<ChatScrollRequest>? _scrollRequests;
  final ValueNotifier<DateTime?> _floatingDate = ValueNotifier(null);
  Timer? _floatingDateTimer;
  bool _userScrolling = false;
  final GlobalKey _listKey = GlobalKey();
  final ValueNotifier<_MentionQuery?> _mentionQuery = ValueNotifier(null);
  // Users picked from the mention suggestions for the current draft.
  final List<ChatUser> _pickedMentions = [];
  final ValueNotifier<Map<String, _Translation>> _translations =
      ValueNotifier(const {});
  Duration? _slowRemaining;
  Timer? _slowTimer;
  final ValueNotifier<Map<String, int>> _versionIndex = ValueNotifier(const {});
  final ValueNotifier<List<String>> _pendingMentions = ValueNotifier(const []);

  ScrollController get _scrollController =>
      widget.scrollController ?? (_ownScrollController ??= ScrollController());

  ChatLocalizations get _l10n =>
      widget.localizations ??
      ChatLocalizations.forLocale(Localizations.maybeLocaleOf(context));

  /// Previews resolved for messages and for the input.
  late final LinkPreviewCache _linkPreviewCache =
      LinkPreviewCache(widget.linkPreviews?.cacheSize ?? 200);

  /// Preview shown above the input, or `null`.
  final ValueNotifier<_ComposerLinkState?> _composerLink = ValueNotifier(null);

  /// The link the user closed in the input; it stays hidden until the link
  /// changes.
  Uri? _dismissedComposerLink;
  Timer? _composerLinkTimer;

  /// Messages already reported to `ChatLinkPreviewOptions.onResolved`.
  final Set<String> _reportedPreviews = {};

  ChatLinkPreviewStyle get _linkPreviewStyle =>
      widget.linkPreviews?.style ?? const ChatLinkPreviewStyle();

  /// Whether messages by [message]'s author get automatic previews.
  bool _resolvesPreviewsOf(ChatMessage message) {
    final options = widget.linkPreviews;
    if (options?.resolver == null) return false;
    return options!.resolveIncoming || _isOutgoing(message);
  }

  /// Reports an automatic preview once per message.
  void _reportPreview(ChatMessage message, ChatLinkPreview preview) {
    final onResolved = widget.linkPreviews?.onResolved;
    if (onResolved == null || !_reportedPreviews.add(message.id)) return;
    onResolved(message, preview);
  }

  void _onComposerLinkChanged() {
    final options = widget.linkPreviews;
    final resolver = options?.resolver;
    final editing = widget.controller.composer.editing.value != null;
    final link = resolver == null || !options!.showInComposer || editing
        ? null
        : firstPreviewableLink(_textController.text, widget.linkPolicy);
    if (link == null || link == _dismissedComposerLink) {
      if (link == null) _dismissedComposerLink = null;
      _composerLinkTimer?.cancel();
      _composerLink.value = null;
      return;
    }
    if (_composerLink.value?.url == link) return;
    _composerLinkTimer?.cancel();
    if (_linkPreviewCache.isResolved(link)) {
      final preview = _linkPreviewCache.get(link);
      _composerLink.value =
          preview == null ? null : _ComposerLinkState(link, preview);
      return;
    }
    _composerLink.value = null;
    _composerLinkTimer = Timer(options!.composerDebounce, () async {
      if (!mounted) return;
      _composerLink.value = _ComposerLinkState(link, null);
      final preview = await _linkPreviewCache.resolve(link, resolver!);
      if (!mounted || _composerLink.value?.url != link) return;
      _composerLink.value =
          preview == null ? null : _ComposerLinkState(link, preview);
    });
  }

  void _dismissComposerLink() {
    _dismissedComposerLink = _composerLink.value?.url;
    _composerLinkTimer?.cancel();
    _composerLink.value = null;
  }

  /// Whether the user closed the preview of the first link of [text].
  bool _composerLinkDismissedFor(String text) {
    final dismissed = _dismissedComposerLink;
    return dismissed != null &&
        firstPreviewableLink(text, widget.linkPolicy) == dismissed;
  }

  /// The preview above the input, if it belongs to the first link of [text].
  ChatLinkPreview? _composerPreviewFor(String text) {
    final state = _composerLink.value;
    if (state == null || state.preview == null) return null;
    final link = firstPreviewableLink(text, widget.linkPolicy);
    return link == state.url ? state.preview : null;
  }

  @override
  void initState() {
    super.initState();
    _textController.text = widget.controller.composer.draft.value;
    _textController.addListener(_onComposerTextChanged);
    _textController.addListener(_saveDraft);
    _textController.addListener(_onComposerLinkChanged);
    _attachController(widget.controller);
    _scrollController.addListener(_onScroll);
    _resetKnownMessages();
    _rebuildEntries();
    _scheduleLoadMoreCheck();
    final unread = widget.firstUnreadMessageId;
    if (unread != null) {
      final messages = widget.controller.messages;
      final start = messages.indexWhere((m) => m.id == unread);
      if (start != -1) {
        _pendingMentions.value = [
          for (final m in messages.skip(start))
            if (_mentionsMe(m)) m.id,
        ];
      }
      WidgetsBinding.instance.addPostFrameCallback(
        // Low enough that the "New messages" line above it stays in view.
        (_) => _scrollToMessage(unread, highlight: false, alignment: 0.6),
      );
    }
  }

  @override
  void didUpdateWidget(ChatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detachController(oldWidget.controller);
      _attachController(widget.controller);
      _anchorId = null;
      _resetKnownMessages();
      _restartPaging();
    }
    if (oldWidget.scrollController != widget.scrollController) {
      (oldWidget.scrollController ?? _ownScrollController)
          ?.removeListener(_onScroll);
      _scrollController.addListener(_onScroll);
    }
    _linkPreviewCache.maxEntries = widget.linkPreviews?.cacheSize ?? 200;
    if (oldWidget.connectionState != ChatConnectionState.online &&
        widget.connectionState == ChatConnectionState.online) {
      _flushQueued();
    }
    // Rebuilding the entries walks every message: only do it when a setting
    // they depend on changed, not on every rebuild of the parent.
    if (oldWidget.currentUser.id != widget.currentUser.id) _onNewestChanged();
    if (oldWidget.controller != widget.controller ||
        _entrySettingsChanged(oldWidget)) {
      _builtRevision = -1;
      _rebuildEntries();
    }
  }

  bool _entrySettingsChanged(ChatView old) =>
      old.currentUser.id != widget.currentUser.id ||
      old.showDateSeparators != widget.showDateSeparators ||
      old.groupingInterval != widget.groupingInterval ||
      old.firstUnreadMessageId != widget.firstUnreadMessageId ||
      (old.threadRoot == null) != (widget.threadRoot == null) ||
      (old.onLoadMore == null) != (widget.onLoadMore == null);

  @override
  void dispose() {
    _detachController(widget.controller);
    _scrollController.removeListener(_onScroll);
    _ownScrollController?.dispose();
    _textController
      ..removeListener(_saveDraft)
      ..removeListener(_onComposerLinkChanged)
      ..dispose();
    _composerLinkTimer?.cancel();
    _composerLink.dispose();
    _linkPreviewCache.dispose();
    _focusNode.dispose();
    _showScrollButton.dispose();
    _unreadCount.dispose();
    _highlightedId.dispose();
    _menuMessageId.dispose();
    _highlightTimer?.cancel();
    _floatingDate.dispose();
    _floatingDateTimer?.cancel();
    _mentionQuery.dispose();
    _translations.dispose();
    _versionIndex.dispose();
    _pendingMentions.dispose();
    _streamingId.dispose();
    _slowTimer?.cancel();
    super.dispose();
  }

  // Hands the queued messages to onSendQueued once per reconnection, even
  // when several views (a chat and its thread) share the controller.
  void _flushQueued() {
    final onSendQueued = widget.onSendQueued;
    final controller = widget.controller;
    if (onSendQueued == null || _flushingQueued[controller] != null) return;
    final queued = controller.queuedMessages;
    if (queued.isEmpty) return;
    _flushingQueued[controller] = true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _flushingQueued[controller] = null,
    );
    onSendQueued(queued);
  }

  // The ID of the newest message while another user streams it, for the
  // stop button. Follows that message without rebuilding for each token.
  final ValueNotifier<String?> _streamingId = ValueNotifier(null);
  ValueListenable<ChatMessage>? _newestWatch;

  void _watchNewest() {
    final messages = widget.controller.messages;
    final newest = messages.isEmpty ? null : messages.last;
    final watched = _newestWatch;
    if (watched == null || newest == null || watched.value.id != newest.id) {
      watched?.removeListener(_onNewestChanged);
      final watch = newest == null ? null : widget.controller.watch(newest.id);
      watch?.addListener(_onNewestChanged);
      _newestWatch = watch;
    }
    _onNewestChanged();
  }

  void _unwatchNewest() {
    _newestWatch?.removeListener(_onNewestChanged);
    _newestWatch = null;
  }

  void _onNewestChanged() {
    final latest = _newestWatch?.value;
    _streamingId.value =
        latest is TextMessage && latest.isStreaming && !_isOutgoing(latest)
            ? latest.id
            : null;
  }

  // Messages from other users being streamed, to announce once when each
  // one ends. Never announced per token.
  final Set<String> _streamingFromOthers = {};

  void _onContentChanged() {
    final id = widget.controller.lastContentChangeId;
    if (id == null) {
      // Several messages changed at once: check the ones being streamed.
      for (final streamingId in _streamingFromOthers.toList()) {
        final message = widget.controller.messageById(streamingId);
        if (message != null) _trackStream(message);
      }
      return;
    }
    final message = widget.controller.messageById(id);
    if (message != null) _trackStream(message);
  }

  void _trackStream(ChatMessage message) {
    if (message is! TextMessage || _isOutgoing(message)) return;
    if (message.isStreaming) {
      _streamingFromOthers.add(message.id);
    } else if (_streamingFromOthers.remove(message.id) && mounted) {
      final l10n = _l10n;
      // sendAnnouncement needs Flutter 3.35; chatx still supports 3.27.
      // ignore: deprecated_member_use
      SemanticsService.announce(
        l10n.answerComplete(message.author.displayName ?? l10n.someone),
        Directionality.of(context),
      );
    }
  }

  void _attachController(ChatController controller) {
    _conversationRevision = controller.conversationRevision;
    controller
      ..addListener(_onMessagesChanged)
      ..contentChanges.addListener(_onContentChanged)
      ..selectedIds.addListener(_onSelectionChanged);
    controller.composer
      ..editing.addListener(_onEditingChanged)
      ..replyingTo.addListener(_onReplyingChanged)
      ..draft.addListener(_onDraftChanged);
    _watchNewest();
    _scrollRequests = controller.scrollRequests.listen(
      (request) => _scrollToMessage(
        request.messageId,
        highlight: request.highlight,
      ),
    );
  }

  void _detachController(ChatController controller) {
    _streamingFromOthers.clear();
    controller
      ..removeListener(_onMessagesChanged)
      ..contentChanges.removeListener(_onContentChanged)
      ..selectedIds.removeListener(_onSelectionChanged);
    controller.composer
      ..editing.removeListener(_onEditingChanged)
      ..replyingTo.removeListener(_onReplyingChanged)
      ..draft.removeListener(_onDraftChanged);
    _unwatchNewest();
    _scrollRequests?.cancel();
    _scrollRequests = null;
  }

  void _onSelectionChanged() => setState(() {});

  void _onEditingChanged() {
    final editing = widget.controller.composer.editing.value;
    final previous = _editingMessage;
    _editingMessage = editing;
    if (editing is TextMessage) {
      if (previous == null) _draftBeforeEdit = _textController.text;
      _textController.value = TextEditingValue(
        text: editing.text,
        selection: TextSelection.collapsed(offset: editing.text.length),
      );
      _focusNode.requestFocus();
    } else if (previous != null) {
      // Leaving edit mode brings back what the user was typing before.
      _textController.text = _draftBeforeEdit;
    }
    setState(() {});
  }

  void _saveDraft() {
    if (_editingMessage != null) return;
    final text = _textController.text;
    if (widget.controller.composer.draft.value != text) {
      widget.controller.composer.setDraft(text);
    }
  }

  // Shows a draft set from outside, for example cleared by
  // `setMessages(newConversation: true)`.
  void _onDraftChanged() {
    if (_editingMessage != null) return;
    final draft = widget.controller.composer.draft.value;
    if (_textController.text != draft) _textController.text = draft;
  }

  String? _replyingToId;

  // Focuses the input when a reply starts, not when its message updates.
  void _onReplyingChanged() {
    final id = widget.controller.composer.replyingTo.value?.id;
    if (id != null && id != _replyingToId) _focusNode.requestFocus();
    _replyingToId = id;
  }

  void _resetKnownMessages() {
    final messages = widget.controller.messages;
    _knownIds
      ..clear()
      ..addAll(messages.map((m) => m.id));
    _newestId = messages.isEmpty ? null : messages.last.id;
  }

  /// Distance from the newest message, in pixels.
  double get _distanceFromBottom {
    if (!_scrollController.hasClients) return 0;
    final position = _scrollController.position;
    if (!position.hasContentDimensions) return 0;
    return position.pixels - position.minScrollExtent;
  }

  bool get _isAwayFromBottom => _distanceFromBottom > _scrollButtonOffset;

  void _onMessagesChanged() {
    if (widget.controller.conversationRevision != _conversationRevision) {
      _conversationRevision = widget.controller.conversationRevision;
      _restartPaging();
    }
    final messages = widget.controller.messages;
    final hadMessages = _knownIds.isNotEmpty;

    // New messages at the bottom, newest first.
    final arrived = <ChatMessage>[];
    for (var i = messages.length - 1; i >= 0; i--) {
      final message = messages[i];
      if (message.id == _newestId || _knownIds.contains(message.id)) break;
      // A message whose ID was replaced is not new.
      final previous = widget.controller.previousIdOf(message.id);
      if (previous != null &&
          (previous == _newestId || _knownIds.contains(previous))) {
        _knownIds.add(message.id);
        break;
      }
      arrived.add(message);
    }

    if (arrived.isNotEmpty && (hadMessages || arrived.length == 1)) {
      if (arrived.length <= 3) {
        _animatedIds.addAll(arrived.map((m) => m.id));
      }
      if (arrived.any(_isOutgoing)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      } else if (_isAwayFromBottom) {
        _unreadCount.value += arrived.where((m) => m is! SystemMessage).length;
        final mentions = [
          for (final m in arrived.reversed)
            if (_mentionsMe(m)) m.id,
        ];
        if (mentions.isNotEmpty) {
          _pendingMentions.value = [..._pendingMentions.value, ...mentions];
        }
      }
    }

    _knownIds.addAll(arrived.map((m) => m.id));
    arrived.forEach(_trackStream);
    _newestId = messages.isEmpty ? null : messages.last.id;
    _watchNewest();
    setState(_rebuildEntries);
    _scheduleLoadMoreCheck();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final distance = _distanceFromBottom;
    _showScrollButton.value = distance > _scrollButtonOffset;
    if (distance < 40) _unreadCount.value = 0;
    // Only the user's own scrolling marks mentions as seen, not jumps.
    if (_userScrolling) _markVisibleMentions();
    _atBottom = distance <= 4;
  }

  // Keeps the newest message in view while the user is at the bottom, as
  // new messages or the typing indicator extend the list downward.
  bool _onMetricsChanged(ScrollMetricsNotification notification) {
    if (notification.depth != 0 || !_atBottom || _scrollingTo > 0) {
      return false;
    }
    final position = _scrollController.position;
    if (position.pixels != position.minScrollExtent) {
      position.jumpTo(position.minScrollExtent);
    }
    return false;
  }

  bool _isOutgoing(ChatMessage message) =>
      message is! SystemMessage && message.author.id == widget.currentUser.id;

  void _rebuildEntries() {
    final messages = widget.controller.messages;
    if (_canAppendOnly(messages)) {
      _rebuildNewer(messages, _builtAnchorIndex);
      return;
    }
    _lastOutgoingId = null;
    for (var i = messages.length - 1; i >= 0; i--) {
      if (_isOutgoing(messages[i])) {
        _lastOutgoingId = messages[i].id;
        break;
      }
    }

    var anchorIndex = -1;
    if (_anchorId != null) {
      for (var i = messages.length - 1; i >= 0; i--) {
        if (messages[i].id == _anchorId) {
          anchorIndex = i;
          break;
        }
      }
    }
    if (anchorIndex == -1) {
      anchorIndex = messages.length - 1;
      _anchorId = messages.isEmpty ? null : messages.last.id;
    }

    _MessageEntry entryAt(int i) {
      final message = messages[i];
      final older = i > 0 ? messages[i - 1] : null;
      final newer = i < messages.length - 1 ? messages[i + 1] : null;
      return _MessageEntry(
        message.id,
        isFirstInGroup: older == null || !_sameGroup(older, message),
        isLastInGroup: newer == null || !_sameGroup(message, newer),
      );
    }

    bool startsDay(int i) =>
        widget.showDateSeparators &&
        (i == 0 ||
            !DateUtils.isSameDay(
              messages[i - 1].createdAt.toLocal(),
              messages[i].createdAt.toLocal(),
            ));

    // Center sliver, bottom to top: newest anchored message first.
    final entries = <_Entry>[];
    for (var i = anchorIndex; i >= 0; i--) {
      entries.add(entryAt(i));
      if (messages[i].id == widget.firstUnreadMessageId) {
        entries.add(const _UnreadEntry());
      }
      if (startsDay(i)) {
        entries.add(
          _DateEntry(DateUtils.dateOnly(messages[i].createdAt.toLocal())),
        );
      }
    }
    if (widget.threadRoot != null) entries.add(const _ThreadRootEntry());
    if (widget.onLoadMore != null) entries.add(const _LoaderEntry());

    // Sliver below the anchor, top to bottom: oldest new message first.
    final newer = <_Entry>[];
    for (var i = anchorIndex + 1; i < messages.length; i++) {
      if (startsDay(i)) {
        newer.add(
          _DateEntry(DateUtils.dateOnly(messages[i].createdAt.toLocal())),
        );
      }
      if (messages[i].id == widget.firstUnreadMessageId) {
        newer.add(const _UnreadEntry());
      }
      newer.add(entryAt(i));
    }
    newer.add(const _TypingEntry());

    _entries = entries;
    _indexByKey = {
      for (var i = 0; i < entries.length; i++) entries[i].key: i,
    };
    _newerEntries = newer;
    _newerIndexByKey = {
      for (var i = 0; i < newer.length; i++) newer[i].key: i,
    };
    _builtRevision = widget.controller.structureRevision;
    _builtAnchorIndex = anchorIndex;
    _builtFor = widget.controller;
  }

  /// Whether only messages after the anchor changed since the last full
  /// rebuild, so the history part of the list can be kept as is.
  bool _canAppendOnly(List<ChatMessage> messages) =>
      identical(_builtFor, widget.controller) &&
      _builtRevision == widget.controller.structureRevision &&
      _builtAnchorIndex >= 0 &&
      _builtAnchorIndex < messages.length &&
      messages[_builtAnchorIndex].id == _anchorId;

  /// Rebuilds the entries below the anchor and refreshes the anchor itself,
  /// whose grouping depends on the message after it. O(new messages).
  void _rebuildNewer(List<ChatMessage> messages, int anchorIndex) {
    final last = messages.last;
    if (_isOutgoing(last)) _lastOutgoingId = last.id;

    _MessageEntry entryAt(int i) {
      final message = messages[i];
      final older = i > 0 ? messages[i - 1] : null;
      final newer = i < messages.length - 1 ? messages[i + 1] : null;
      return _MessageEntry(
        message.id,
        isFirstInGroup: older == null || !_sameGroup(older, message),
        isLastInGroup: newer == null || !_sameGroup(message, newer),
      );
    }

    final entries = List<_Entry>.of(_entries);
    entries[0] = entryAt(anchorIndex);
    _entries = entries;

    final newer = <_Entry>[];
    for (var i = anchorIndex + 1; i < messages.length; i++) {
      if (widget.showDateSeparators &&
          !DateUtils.isSameDay(
            messages[i - 1].createdAt.toLocal(),
            messages[i].createdAt.toLocal(),
          )) {
        newer.add(
          _DateEntry(DateUtils.dateOnly(messages[i].createdAt.toLocal())),
        );
      }
      if (messages[i].id == widget.firstUnreadMessageId) {
        newer.add(const _UnreadEntry());
      }
      newer.add(entryAt(i));
    }
    newer.add(const _TypingEntry());
    _newerEntries = newer;
    _newerIndexByKey = {
      for (var i = 0; i < newer.length; i++) newer[i].key: i,
    };
  }

  bool _sameGroup(ChatMessage older, ChatMessage newer) {
    if (older is SystemMessage || newer is SystemMessage) return false;
    if (older.author.id != newer.author.id) return false;
    if (newer.id == widget.firstUnreadMessageId) return false;
    final a = older.createdAt.toLocal();
    final b = newer.createdAt.toLocal();
    return DateUtils.isSameDay(a, b) &&
        b.difference(a).abs() <= widget.groupingInterval;
  }

  void _scheduleLoadMoreCheck() {
    if (widget.onLoadMore == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.hasContentDimensions &&
          position.extentAfter < widget.loadMoreThreshold) {
        _loadMore();
      }
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth == 0) {
      if (notification is ScrollStartNotification) {
        _userScrolling = notification.dragDetails != null;
      }
      if (widget.showFloatingDate) _updateFloatingDate(notification);
      if (notification is ScrollEndNotification) {
        if (_userScrolling) _markVisibleMentions();
        _userScrolling = false;
      }
    }
    if (notification.depth == 0 &&
        notification.metrics.extentAfter < widget.loadMoreThreshold) {
      _loadMore();
    }
    return false;
  }

  // Forgets the paging state of the previous controller or conversation and
  // checks whether the new one needs older messages.
  void _restartPaging() {
    _loadGeneration++;
    _loadingMore = false;
    _hasMore = true;
    _loadFailed = false;
    _scheduleLoadMoreCheck();
  }

  Future<void> _loadMore() async {
    final onLoadMore = widget.onLoadMore;
    if (onLoadMore == null || _loadingMore || !_hasMore || _loadFailed) {
      return;
    }
    final generation = _loadGeneration;
    setState(() => _loadingMore = true);
    try {
      final hasMore = await onLoadMore();
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loadingMore = false;
        _hasMore = hasMore;
      });
      if (hasMore) _scheduleLoadMoreCheck();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'chatx',
          context: ErrorDescription('while loading older messages'),
        ),
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loadingMore = false;
        _loadFailed = true;
      });
    }
  }

  void _retryLoadMore() {
    setState(() => _loadFailed = false);
    unawaited(_loadMore());
  }

  void _scrollToBottom() {
    if (!mounted || !_scrollController.hasClients) return;
    _unreadCount.value = 0;
    final distance = _distanceFromBottom;
    if (distance <= 0) return;
    final bottom = _scrollController.position.minScrollExtent;
    if (MediaQuery.disableAnimationsOf(context) || distance > 4000) {
      _scrollController.jumpTo(bottom);
    } else {
      _scrollController.animateTo(
        bottom,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Scrolls until the message with [id] is visible, then optionally flashes
  /// it. Works for messages that are not built yet by estimating their
  /// position first.
  Future<void> _scrollToMessage(
    String id, {
    bool highlight = true,
    double alignment = 0.5,
  }) async {
    final key = ValueKey<String>(id);
    final index = _indexByKey[key];
    final isNewer = _newerIndexByKey.containsKey(key);
    if ((index == null && !isNewer) || !_scrollController.hasClients) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _scrollingTo++;
    try {
      await _scrollToRow(
        id,
        index: index,
        isNewer: isNewer,
        highlight: highlight,
        alignment: alignment,
        reduceMotion: reduceMotion,
      );
    } finally {
      _scrollingTo--;
    }
  }

  Future<void> _scrollToRow(
    String id, {
    required int? index,
    required bool isNewer,
    required bool highlight,
    required double alignment,
    required bool reduceMotion,
  }) async {
    for (var attempt = 0; attempt < 10 && mounted; attempt++) {
      final rowContext = _rowContexts[id];
      if (rowContext != null && rowContext.mounted) {
        await Scrollable.ensureVisible(
          rowContext,
          alignment: alignment,
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
        if (highlight && mounted) _flash(id);
        return;
      }
      final position = _scrollController.position;
      if (isNewer) {
        // Messages below the anchor are close to the bottom.
        _scrollController.jumpTo(position.minScrollExtent);
      } else {
        final averageExtent =
            (position.maxScrollExtent + position.viewportDimension) /
                math.max(1, _entries.length);
        final target = (index! * averageExtent - position.viewportDimension / 2)
            .clamp(position.minScrollExtent, position.maxScrollExtent);
        _scrollController.jumpTo(target);
      }
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  void _flash(String id) {
    _highlightTimer?.cancel();
    _highlightedId.value = id;
    _highlightTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) _highlightedId.value = null;
    });
  }

  bool _sends(ChatSendFeature feature) => widget.sendFeatures.contains(feature);

  bool get _canEdit => _sends(ChatSendFeature.edit);

  bool get _canAttach => _sends(ChatSendFeature.attachments);

  bool get _canSchedule => _sends(ChatSendFeature.schedule);

  bool get _canSendStickers => _sends(ChatSendFeature.stickers);

  bool get _canSendScheduledNow => _sends(ChatSendFeature.sendScheduledNow);

  void _sendText(String text, ChatMessage? replyTo) {
    widget.onSend(OutgoingText(
      text,
      replyTo: replyTo,
      linkPreview: _composerPreviewFor(text),
      linkPreviewDismissed: _composerLinkDismissedFor(text),
      mentions: _takeMentions(text),
    ));
    _dismissedComposerLink = null;
    _composerLinkTimer?.cancel();
    _composerLink.value = null;
  }

  void _sendSticker(ChatSticker sticker) {
    final composer = widget.controller.composer;
    widget.onSend(OutgoingSticker(sticker, replyTo: composer.replyingTo.value));
    composer.cancelReply();
    _scrollToBottom();
  }

  void _sendScheduledNow(ChatMessage message) =>
      widget.onSend(OutgoingScheduledNow(message));

  void _handleSend(String text) {
    final controller = widget.controller;
    final editing = controller.composer.editing.value;
    if (editing is TextMessage) {
      if (_canEdit) widget.onSend(OutgoingEdit(editing, text));
      controller.composer.cancelEditing();
      return;
    }
    // Slow mode also applies to quick replies and prompts.
    if (_slowRemaining != null) return;
    final replyTo = controller.composer.replyingTo.value;
    final attachments = controller.composer.attachments.value;
    if (attachments.isNotEmpty && _canAttach) {
      widget.onSend(
        OutgoingAttachments(attachments, caption: text, replyTo: replyTo),
      );
      controller.composer.clearAttachments();
    } else if (text.isNotEmpty) {
      _sendText(text, replyTo);
    } else {
      return;
    }
    controller.composer.cancelReply();
    _startSlowMode();
    _scrollToBottom();
  }

  void _startSlowMode() {
    final slowMode = widget.moderation.slowMode;
    if (slowMode == null || slowMode <= Duration.zero) return;
    _slowTimer?.cancel();
    setState(() => _slowRemaining = slowMode);
    _slowTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      final left = _slowRemaining! - const Duration(seconds: 1);
      if (left <= Duration.zero) timer.cancel();
      setState(() => _slowRemaining = left <= Duration.zero ? null : left);
    });
  }

  /// Hands [text] to [ChatView.onCopyText], or to the clipboard.
  void _copy(String text) {
    final onCopy = widget.onCopyText;
    if (onCopy != null) {
      onCopy(text);
    } else {
      Clipboard.setData(ClipboardData(text: text));
    }
  }

  /// Whether [message] mentions the current user with `@Name`.
  bool _mentionsMe(ChatMessage message) {
    final name = widget.currentUser.name;
    if (name == null ||
        name.isEmpty ||
        _isOutgoing(message) ||
        message is! TextMessage) {
      return false;
    }
    return RegExp(
      '(^|[^\\w])@${RegExp.escape(name)}(?![\\w])',
      caseSensitive: false,
    ).hasMatch(message.text);
  }

  /// Removes the mentions whose rows are on screen: the user saw them.
  void _markVisibleMentions() {
    final pending = _pendingMentions.value;
    if (pending.isEmpty) return;
    final list = _listKey.currentContext?.findRenderObject();
    if (list is! RenderBox || !list.hasSize) return;
    final viewport = list.localToGlobal(Offset.zero) & list.size;
    final unseen = [
      for (final id in pending)
        if (!_isOnScreen(id, viewport)) id,
    ];
    if (unseen.length != pending.length) _pendingMentions.value = unseen;
  }

  bool _isOnScreen(String id, Rect viewport) {
    final rowContext = _rowContexts[id];
    if (rowContext == null || !rowContext.mounted) return false;
    final box = rowContext.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return rect.overlaps(viewport);
  }

  void _jumpToMention() {
    final pending = _pendingMentions.value;
    if (pending.isEmpty) return;
    HapticFeedback.selectionClick();
    _scrollToMessage(pending.first);
    _pendingMentions.value = pending.sublist(1);
  }

  Future<void> _pickDateAndJump() async {
    final messages = widget.controller.messages;
    if (messages.isEmpty) return;
    final first = DateUtils.dateOnly(messages.first.createdAt.toLocal());
    final last = DateUtils.dateOnly(messages.last.createdAt.toLocal());
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: _floatingDate.value ?? last,
      helpText: _l10n.jumpToDate,
    );
    if (date == null || !mounted) return;
    widget.controller.scrollToDate(date);
  }

  void _sendPrompt(ChatPrompt prompt) {
    HapticFeedback.selectionClick();
    _sendText(prompt.message, null);
    _scrollToBottom();
  }

  /// Edits the newest text message of the current user (up arrow).
  void _editLastMessage() {
    if (!_canEdit) return;
    final messages = widget.controller.messages;
    for (var i = messages.length - 1; i >= 0; i--) {
      final message = messages[i];
      if (_isOutgoing(message) &&
          message is TextMessage &&
          message.deletedAt == null) {
        widget.controller.composer.startEditing(message);
        return;
      }
    }
  }

  void _onEscape() {
    final controller = widget.controller;
    if (controller.composer.editing.value != null) {
      controller.composer.cancelEditing();
    } else if (controller.composer.replyingTo.value != null) {
      controller.composer.cancelReply();
    } else {
      controller.composer.clearAttachments();
    }
  }

  void _onContentInserted(KeyboardInsertedContent content) {
    final data = content.data;
    if (data == null || !_canAttach) return;
    final name = Uri.tryParse(content.uri)?.pathSegments.lastOrNull ?? 'image';
    widget.controller.composer.addAttachments([
      ChatAttachment(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        kind: content.mimeType.startsWith('image/')
            ? ChatAttachmentKind.image
            : ChatAttachmentKind.file,
        bytes: data,
        sizeBytes: data.length,
        mimeType: content.mimeType,
      ),
    ]);
  }

  Future<void> _schedule(String text) async {
    if (!_canSchedule) return;
    final at = await _pickScheduleTime(context);
    if (at == null || !mounted) return;
    final replyTo = widget.controller.composer.replyingTo.value;
    widget.onSend(OutgoingText(
      text,
      replyTo: replyTo,
      scheduledFor: at,
      linkPreview: _composerPreviewFor(text),
      linkPreviewDismissed: _composerLinkDismissedFor(text),
      mentions: _takeMentions(text),
    ));
    widget.controller.composer.cancelReply();
    _textController.clear();
  }

  void _startReply(ChatMessage message) {
    widget.controller.composer.startReply(message);
  }

  void _onSwipe(ChatMessage message, [ChatSwipeAction? custom]) {
    final action = custom ?? widget.swipeAction;
    if (action == null) return;
    final onTriggered = action.onTriggered;
    if (onTriggered != null) {
      onTriggered(message);
    } else {
      _startReply(message);
    }
  }

  // The links a user can open from the menu, or `null` when there are none
  // or nothing would open them.
  List<(String, Uri)>? _linksOf(ChatMessage message) {
    if (message is! TextMessage || widget.onLinkTap == null) return null;
    final text = widget.textSanitizer(message.text);
    final links = allowedLinks(text, widget.linkPolicy);
    return links.isEmpty ? null : links;
  }

  List<ChatMessageAction> _defaultActions(ChatMessage message) {
    final l10n = _l10n;
    final mine = _isOutgoing(message);
    final streaming = message is TextMessage && message.isStreaming;
    if (message.deletedAt != null) return const [];
    if (message.scheduledFor != null) {
      return [
        if (_canSendScheduledNow)
          ChatMessageAction(
            id: 'send_now',
            label: l10n.sendNow,
            icon: Icons.send_rounded,
            onSelected: _sendScheduledNow,
          ),
        if (message is TextMessage && _canEdit)
          ChatMessageAction(
            id: 'edit',
            label: l10n.edit,
            icon: Icons.edit_outlined,
            onSelected: (m) =>
                widget.controller.composer.startEditing(m as TextMessage),
          ),
        if (widget.onDeleteMessage != null)
          ChatMessageAction(
            id: 'delete',
            label: l10n.delete,
            icon: Icons.delete_outline_rounded,
            isDestructive: true,
            onSelected: _confirmed(widget.onDeleteMessage!, everyone: false),
          ),
      ];
    }
    final saved = widget.controller.isSaved(message.id);
    return [
      if (!streaming)
        ChatMessageAction(
          id: 'reply',
          label: l10n.reply,
          icon: Icons.reply_rounded,
          onSelected: _startReply,
        ),
      if (message is TextMessage)
        ChatMessageAction.copyText(
          id: 'copy',
          label: l10n.copy,
          icon: Icons.copy_rounded,
          onCopy: widget.onCopyText,
        ),
      if (_linksOf(message) case final links? when !streaming)
        ChatMessageAction(
          id: 'links',
          label: l10n.links,
          icon: Icons.link_rounded,
          onSelected: (_) => _showLinks(
            context,
            links,
            l10n,
            onLinkTap: widget.onLinkTap!,
          ),
        ),
      if (message is TextMessage && !streaming && widget.ai.onTranslate != null)
        ChatMessageAction(
          id: 'translate',
          label: l10n.translate,
          icon: Icons.translate_rounded,
          onSelected: (m) => _translate(m as TextMessage),
        ),
      if (mine && !streaming && message is TextMessage && _canEdit)
        ChatMessageAction(
          id: 'edit',
          label: l10n.edit,
          icon: Icons.edit_outlined,
          onSelected: (m) =>
              widget.controller.composer.startEditing(m as TextMessage),
        ),
      if (widget.onPinMessage != null)
        widget.controller.isPinned(message.id)
            ? ChatMessageAction(
                id: 'unpin',
                label: l10n.unpin,
                icon: Icons.push_pin_rounded,
                onSelected: (m) => widget.onPinMessage!(m, false),
              )
            : ChatMessageAction(
                id: 'pin',
                label: l10n.pin,
                icon: Icons.push_pin_outlined,
                onSelected: (m) => widget.onPinMessage!(m, true),
              ),
      if (widget.onForwardMessages != null && !streaming)
        ChatMessageAction(
          id: 'forward',
          label: l10n.forward,
          icon: Icons.shortcut_rounded,
          onSelected: (m) => widget.onForwardMessages!([m]),
        ),
      if (mine && widget.showReadReceipts && message.receipts.isNotEmpty)
        ChatMessageAction(
          id: 'info',
          label: l10n.messageInfo,
          icon: Icons.info_outline_rounded,
          onSelected: (m) => _showMessageInfo(
            context,
            m,
            l10n,
            sanitize: widget.textSanitizer,
          ),
        ),
      if (widget.onSaveMessage != null)
        ChatMessageAction(
          id: saved ? 'unsave' : 'save',
          label: saved ? l10n.unsave : l10n.save,
          icon: saved
              ? Icons.bookmark_remove_outlined
              : Icons.bookmark_add_outlined,
          onSelected: (m) => widget.onSaveMessage!(m, !saved),
        ),
      if (widget.enableSelection)
        ChatMessageAction(
          id: 'select',
          label: l10n.select,
          icon: Icons.check_circle_outline_rounded,
          onSelected: (m) => widget.controller.toggleSelection(m.id),
        ),
      if (!mine && widget.moderation.onReportMessage != null)
        ChatMessageAction(
          id: 'report',
          label: l10n.report,
          icon: Icons.flag_outlined,
          isDestructive: true,
          onSelected: widget.moderation.onReportMessage!,
        ),
      if (!mine && widget.moderation.onBlockUser != null)
        ChatMessageAction(
          id: 'block',
          label: l10n.block(message.author.displayName ?? l10n.someone),
          icon: Icons.block_rounded,
          isDestructive: true,
          onSelected: (m) => widget.moderation.onBlockUser!(m.author),
        ),
      if (mine && widget.onDeleteMessage != null)
        ChatMessageAction(
          id: 'delete',
          label: l10n.delete,
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onSelected: _confirmed(widget.onDeleteMessage!, everyone: false),
        ),
      if (mine && widget.moderation.onDeleteForEveryone != null)
        ChatMessageAction(
          id: 'delete_for_everyone',
          label: l10n.deleteForEveryone,
          icon: Icons.delete_forever_outlined,
          isDestructive: true,
          onSelected: _confirmed(
            widget.moderation.onDeleteForEveryone!,
            everyone: true,
          ),
        ),
    ];
  }

  // Runs [delete] after ChatView.confirmDelete agrees, if it is set.
  ValueChanged<ChatMessage> _confirmed(
    ValueChanged<ChatMessage> delete, {
    required bool everyone,
  }) {
    final confirm = widget.confirmDelete;
    if (confirm == null) return delete;
    return (message) async {
      final ok = await confirm(context, message, forEveryone: everyone);
      if (ok && mounted) delete(message);
    };
  }

  Future<void> _handleLongPress(ChatMessage message, BuildContext anchor) {
    if (widget.controller.isSelecting) {
      _toggleSelection(message);
      return Future.value();
    }
    final onLongPress = widget.onMessageLongPress;
    if (onLongPress != null) {
      unawaited(HapticFeedback.mediumImpact());
      onLongPress(message);
      return Future.value();
    }
    if (widget.messageMenuTrigger != ChatMessageMenuTrigger.longPress) {
      return Future.value();
    }
    return _openMenu(message, anchor);
  }

  void _toggleSelection(ChatMessage message) {
    if (message is SystemMessage) return;
    HapticFeedback.selectionClick();
    widget.controller.toggleSelection(message.id);
  }

  void _handleTap(ChatMessage message, BuildContext anchor) {
    if (widget.controller.isSelecting) {
      _toggleSelection(message);
      return;
    }
    if (message is FileMessage && widget.media.onFileTap != null) {
      widget.media.onFileTap!(message);
      return;
    }
    if (message is LocationMessage &&
        widget.contentCallbacks.onLocationTap != null) {
      widget.contentCallbacks.onLocationTap!(message);
      return;
    }
    if (widget.messageMenuTrigger == ChatMessageMenuTrigger.tap) {
      unawaited(_openMenu(message, anchor));
    } else {
      widget.onMessageTap?.call(message);
    }
  }

  // Keyboard: Shift+F10 or the context menu key on a focused bubble do what
  // a long press does, and open the menu when the menu opens on tap.
  void _handleMenuKey(ChatMessage message, BuildContext anchor) {
    if (widget.messageMenuTrigger == ChatMessageMenuTrigger.tap &&
        !widget.controller.isSelecting) {
      unawaited(_openMenu(message, anchor));
    } else {
      unawaited(_handleLongPress(message, anchor));
    }
  }

  // Keyboard: Enter or Space on a focused bubble do what a tap does, or open
  // the menu when a tap would do nothing.
  void _handleActivateKey(ChatMessage message, BuildContext anchor) {
    final tapDoesSomething = widget.controller.isSelecting ||
        widget.messageMenuTrigger == ChatMessageMenuTrigger.tap ||
        widget.onMessageTap != null ||
        message is FileMessage && widget.media.onFileTap != null ||
        message is LocationMessage &&
            widget.contentCallbacks.onLocationTap != null;
    if (tapDoesSomething) {
      _handleTap(message, anchor);
    } else {
      _handleMenuKey(message, anchor);
    }
  }

  Future<void> _openMenu(ChatMessage message, BuildContext anchor) async {
    if (message is SystemMessage) return;
    final defaults = _defaultActions(message);
    final actions =
        widget.messageActionsBuilder?.call(context, message, defaults) ??
            defaults;
    final streaming = message is TextMessage && message.isStreaming;
    final emojis = widget.onReactionSelected == null || streaming
        ? const <String>[]
        : widget.reactionEmojis;
    if (actions.isEmpty && emojis.isEmpty) return;

    unawaited(HapticFeedback.mediumImpact());
    final l10n = _l10n;
    final menu = _showFocusedMenu(
      anchor,
      style: widget.messageMenuStyle,
      actions: actions,
      emojis: emojis,
      message: message,
      currentUserId: widget.currentUser.id,
      l10n: l10n,
      showMore: widget.enableEmojiPicker,
      focusedId: _menuMessageId,
      textSanitizer: widget.textSanitizer,
    );
    final selection = await menu;
    if (!mounted) return;
    _menuMessageId.value = null;
    switch (selection) {
      case _ReactionChoice(:final emoji):
        widget.onReactionSelected?.call(message, emoji);
      case ChatMessageAction(:final onSelected):
        onSelected(message);
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final material = Theme.of(context);
    final theme = ChatThemeData.fallback(material)
        .merge(material.extension<ChatTheme>())
        .merge(widget.theme);
    final l10n = _l10n;
    final editing = _editingMessage != null;

    final slowLeft = _slowRemaining;
    final slowed = slowLeft != null;

    // [streaming] is the newest message while another user streams it.
    Widget buildInput(TextMessage? streaming) {
      final generating =
          streaming != null && widget.ai.onStopGenerating != null;
      final hasAttachments =
          _canAttach && widget.controller.composer.attachments.value.isNotEmpty;
      return widget.builders.inputBuilder
              ?.call(context, _handleSend, _textController) ??
          ChatInput(
            onSend: _handleSend,
            controller: _textController,
            focusNode: _focusNode,
            maxLength: widget.inputMaxLength,
            enabled: widget.inputEnabled && !slowed,
            hintText: slowed
                ? l10n.slowModeWait(
                    _formatDuration(slowLeft),
                  )
                : hasAttachments
                    ? l10n.addCaption
                    : null,
            allowEmptySend: hasAttachments && !editing,
            leading: widget.onAttach == null || editing
                ? null
                : IconButton(
                    key: const Key('chatx_attach_button'),
                    tooltip: l10n.attach,
                    icon: const Icon(Icons.attach_file_rounded),
                    onPressed:
                        widget.inputEnabled && !slowed ? widget.onAttach : null,
                  ),
            onArrowUp: _canEdit ? _editLastMessage : null,
            onEscape: _onEscape,
            onContentInserted: _canAttach ? _onContentInserted : null,
            onTypingChanged: widget.onTypingChanged,
            sendIcon:
                editing ? Icons.check_rounded : Icons.arrow_upward_rounded,
            onRecordStart: editing ? null : widget.media.onVoiceRecordStart,
            onRecordEnd: widget.media.onVoiceRecordEnd,
            showEmojiButton: widget.enableEmojiPicker,
            onStop: generating
                ? () => widget.ai.onStopGenerating!(streaming)
                : null,
            onSchedule: _canSchedule && !editing ? _schedule : null,
            stickerPacks: widget.stickerPacks,
            onSticker: _canSendStickers ? _sendSticker : null,
            imageProviderBuilder: widget.builders.imageProviderBuilder,
          );
    }

    final Widget input;
    if (widget.moderation.readOnly) {
      input = Padding(
        key: const Key('chatx_read_only'),
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline_rounded,
                size: 18, color: theme.typingIndicatorColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.moderation.readOnlyMessage ?? l10n.readOnly,
                textAlign: TextAlign.center,
                style: theme.systemMessageTextStyle,
              ),
            ),
          ],
        ),
      );
    } else {
      // Rebuilt when attachments change, to switch the send button and
      // the placeholder.
      // Rebuilt when the stop button appears or goes away, not for every
      // streamed token.
      input = ValueListenableBuilder<List<ChatAttachment>>(
        valueListenable: widget.controller.composer.attachments,
        builder: (context, _, __) => ValueListenableBuilder<String?>(
          valueListenable: _streamingId,
          builder: (context, id, _) {
            final streaming =
                id == null ? null : widget.controller.messageById(id);
            return buildInput(streaming is TextMessage ? streaming : null);
          },
        ),
      );
    }
    final selecting = widget.controller.isSelecting;

    return ChatScope(
      theme: theme,
      localizations: l10n,
      // A Material ancestor for text fields and ink effects, also when the
      // app is built on `material_ui` (see README).
      child: Material(
        color: theme.backgroundColor,
        child: Column(
          children: [
            _ConnectionBanner(connection: widget.connectionState),
            _PinnedBanner(state: this),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _buildList(theme)),
                  if (widget.showFloatingDate)
                    Positioned(
                      top: 8,
                      left: 0,
                      right: 0,
                      child: _FloatingDate(
                        date: _floatingDate,
                        onTap: _pickDateAndJump,
                      ),
                    ),
                  if (widget.controller.isEmpty && !_loadingMore)
                    Positioned.fill(
                      child: widget.builders.emptyStateBuilder != null
                          ? IgnorePointer(
                              child: Builder(
                                builder: widget.builders.emptyStateBuilder!,
                              ),
                            )
                          : widget.ai.suggestedPrompts.isNotEmpty &&
                                  !widget.moderation.readOnly
                              ? _PromptSuggestions(
                                  state: this,
                                  title: l10n.emptyState,
                                )
                              : IgnorePointer(
                                  child: _EmptyState(text: l10n.emptyState),
                                ),
                    ),
                  PositionedDirectional(
                    end: 12,
                    bottom: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MentionsButton(state: this),
                        const SizedBox(height: 8),
                        _buildScrollButton(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Material(
              color: theme.inputBackgroundColor,
              child: SafeArea(
                top: false,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: selecting
                      ? _SelectionBar(key: const Key('selection'), state: this)
                      : Column(
                          key: const Key('composer'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QuickReplies(state: this),
                            _MentionSuggestions(state: this),
                            _ComposerBanner(
                              controller: widget.controller,
                              currentUser: widget.currentUser,
                              textSanitizer: widget.textSanitizer,
                            ),
                            _ComposerLinkPreview(state: this),
                            _AttachmentTray(state: this),
                            input,
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ChatThemeData theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const horizontalPadding = 12.0;
        final available = constraints.maxWidth - horizontalPadding * 2;
        final maxBubbleWidth = math.max(
          0.0,
          math.min(
            widget.slideBubble?.maxWidth ?? theme.maxBubbleWidth,
            available *
                (widget.slideBubble?.maxWidthFactor ??
                    theme.maxBubbleWidthFactor),
          ),
        );
        Widget item(BuildContext context, _Entry entry) => KeyedSubtree(
              key: entry.key,
              child: _buildEntry(context, entry, theme, maxBubbleWidth),
            );
        return NotificationListener<ScrollMetricsNotification>(
          onNotification: _onMetricsChanged,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScrollNotification,
            child: CustomScrollView(
              key: _listKey,
              controller: _scrollController,
              reverse: true,
              center: _centerKey,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                // Laid out downward from the anchor: newer messages.
                SliverPadding(
                  padding: const EdgeInsets.only(
                    left: horizontalPadding,
                    right: horizontalPadding,
                    bottom: 8,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => item(context, _newerEntries[index]),
                      childCount: _newerEntries.length,
                      findChildIndexCallback: (key) => _newerIndexByKey[key],
                    ),
                  ),
                ),
                // The anchor: history grows upward from here.
                SliverPadding(
                  key: _centerKey,
                  padding: const EdgeInsets.only(
                    left: horizontalPadding,
                    right: horizontalPadding,
                    top: 8,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => item(context, _entries[index]),
                      childCount: _entries.length,
                      findChildIndexCallback: (key) => _indexByKey[key],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEntry(
    BuildContext context,
    _Entry entry,
    ChatThemeData theme,
    double maxBubbleWidth,
  ) {
    switch (entry) {
      case _TypingEntry():
        return _TypingSlot(
          typingUsers: widget.controller.typingUsers,
          currentUser: widget.currentUser,
          indent: widget.showAvatars ? theme.avatarSize + 8 : 0,
          builder: widget.builders.typingIndicatorBuilder,
        );
      case _DateEntry(:final day):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: widget.builders.dateSeparatorBuilder?.call(context, day) ??
                _DateChip(day: day, onTap: _pickDateAndJump),
          ),
        );
      case _UnreadEntry():
        return const _UnreadSeparator();
      case _LoaderEntry():
        return _buildLoader(context);
      case _ThreadRootEntry():
        final root = widget.threadRoot!;
        final l10n = ChatLocalizations.of(context);
        return Column(
          key: const Key('chatx_thread_header'),
          children: [
            _MessageRow(
              state: this,
              listenable: _ConstListenable<ChatMessage>(root),
              isFirstInGroup: true,
              isLastInGroup: true,
              maxBubbleWidth: maxBubbleWidth,
              animate: false,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l10n.threadReplies(widget.controller.length),
                      style: theme.dateSeparatorTextStyle,
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
            ),
          ],
        );
      case _MessageEntry(
          :final id,
          :final isFirstInGroup,
          :final isLastInGroup
        ):
        return _MessageRow(
          state: this,
          listenable: widget.controller.watch(id),
          isFirstInGroup: isFirstInGroup,
          isLastInGroup: isLastInGroup,
          maxBubbleWidth: maxBubbleWidth,
          animate: _animatedIds.remove(id),
        );
    }
  }

  Widget _buildLoader(BuildContext context) {
    final l10n = ChatLocalizations.of(context);
    if (_loadFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton.icon(
            key: const Key('chatx_load_more_retry'),
            onPressed: _retryLoadMore,
            icon: const Icon(Icons.refresh_rounded),
            label: Text('${l10n.loadMoreFailed} ${l10n.retry}'),
          ),
        ),
      );
    }
    if (!_loadingMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: widget.builders.loadMoreIndicatorBuilder?.call(context) ??
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
      ),
    );
  }

  Widget _buildScrollButton() {
    return ValueListenableBuilder<bool>(
      valueListenable: _showScrollButton,
      builder: (context, show, _) {
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        return IgnorePointer(
          ignoring: !show,
          child: AnimatedScale(
            scale: show ? 1 : 0,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: show ? Curves.easeOutBack : Curves.easeInCubic,
            child: ExcludeSemantics(
              excluding: !show,
              child: ValueListenableBuilder<int>(
                valueListenable: _unreadCount,
                builder: (context, unread, _) =>
                    widget.builders.scrollToBottomBuilder
                        ?.call(context, unread, _scrollToBottom) ??
                    _ScrollToBottomButton(
                      unreadCount: unread,
                      onPressed: _scrollToBottom,
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// List entries, in reversed order: index 0 is the bottom of the screen.

sealed class _Entry {
  const _Entry();
  Key get key;
}

enum _Slot { typing, loader, unread, threadRoot }

final class _TypingEntry extends _Entry {
  const _TypingEntry();
  @override
  Key get key => const ValueKey<_Slot>(_Slot.typing);
}

final class _LoaderEntry extends _Entry {
  const _LoaderEntry();
  @override
  Key get key => const ValueKey<_Slot>(_Slot.loader);
}

final class _ThreadRootEntry extends _Entry {
  const _ThreadRootEntry();
  @override
  Key get key => const ValueKey<_Slot>(_Slot.threadRoot);
}

final class _UnreadEntry extends _Entry {
  const _UnreadEntry();
  @override
  Key get key => const ValueKey<_Slot>(_Slot.unread);
}

final class _DateEntry extends _Entry {
  const _DateEntry(this.day);
  final DateTime day;
  @override
  Key get key => ValueKey<DateTime>(day);
}

final class _MessageEntry extends _Entry {
  const _MessageEntry(
    this.id, {
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
  final String id;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  @override
  Key get key => ValueKey<String>(id);
}
