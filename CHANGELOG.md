# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## 0.4.1 - 2026-12-23

### Fixed

- A link preview no longer stays a loading placeholder when other links
  push it out of a small `ChatLinkPreviewOptions.cacheSize` and the screen
  rebuilds. Each message keeps the preview it already got, and the link is
  not asked for again while the message is shown.
- `ChatController.watch` called after `dispose` no longer keeps the
  listenable it returns, which nothing would free.
- A link written as plain text on a look-alike host, such as
  `https://mіbanco.com` with a Cyrillic `і`, shows its punycode host after
  it. `ChatLinkPolicy.isDeceptive` now flags a host that mixes Latin
  letters with another script even when the label shows that same host.
  Hosts in one script, such as `münchen.de`, are not flagged.

## 0.4.0 - 2026-12-23

Robustness, server sync, streaming and accessibility. Some defaults
change: see "Changed" before upgrading.

### Changed

- **Message bodies drop bidirectional overrides by default.**
  `ChatView.textSanitizer` defaults to the new
  `ChatTextSanitizer.stripOverrides`, which removes U+202A to U+202E, so
  `invoice\u202Efdp.exe` cannot read as `invoiceexe.pdf`. Direction marks
  and isolates stay, because Arabic and Hebrew text needs them. `null` now
  means this default; pass the new `ChatTextSanitizer.none` to show text as
  sent. `ChatView.textSanitizer` is no longer nullable.
- `ChatTextSanitizer.strip` also removes U+2061 to U+2064, the soft hyphen,
  U+034F, U+180E and the Hangul fillers U+115F, U+1160, U+3164 and U+FFA0,
  which make names look blank or identical.
- `ChatController.updateStatus` only moves the status forward (queued or
  sending, sent, delivered, read), so delivery reports that arrive out of
  order no longer move a read message back to sent. `failed` is accepted
  until the message is delivered, and a failed message can go back to
  sending or queued to retry. Pass `force: true` for the previous behavior.
- `ChatController.appendText` ignores messages that are not streaming, so
  tokens that arrive after `completeStream` no longer change the answer.
  Its new `version` argument also drops tokens of an earlier answer after
  `startRegeneration`.
- `ChatController.search`, and so `ChatSearchController`, skips messages
  that are still streaming. They are found once `completeStream` ends them.
- Hover buttons (Reply, React, More) are 44×44 instead of 34×32.

### Added

- `ChatView.maxMarkdownLength` and `ChatText.maxMarkdownLength` (default
  100000): longer texts are shown as plain text.
- `ChatText.isStreaming`: partial texts are not kept in the parse cache.
  `ChatView` sets it for streaming messages.
- `ChatController.upsertAll`: inserts or replaces many messages with one
  notification. Use it for history pages, which can contain a message that
  arrived in real time while the page loaded; `insertAll` throws on it.
- `ChatController.conversationRevision`, which changes with
  `setMessages(newConversation: true)`.
- `ChatController.setReaction(id, emoji, userId, reacted:)` and
  `setReactions(id, reactions)`: apply reaction state from your server
  without undoing an optimistic toggle.
- `ChatController.replaceId(oldId, newId)` gives a message the ID your
  server assigned. `messageById`, `watch`, `remove`, replies, pins,
  selection and saved messages keep working with the temporary ID.
  `resolveId`, `previousIdOf` and `ChatMessage.withId` support it.
- `ChatController(typingTimeout:)`: typing users disappear by themselves
  when a "stopped typing" event is lost.
- `OutgoingText.mentions` lists the users picked from the mention
  suggestions. Store their IDs in the new `TextMessage.mentionIds` and only
  those users are shown as mentioned, so a look-alike name cannot fake a
  mention.
- `ChatComposerController.restoreDraft(outgoing)` puts a text that failed
  to send back in the input, with its reply.
- `ChatView.confirmDelete` (`ChatDeleteConfirmation`): asked before
  `onDeleteMessage` and `onDeleteForEveryone` run. chatx shows no dialog
  of its own. The README shows a confirmation and an undo recipe.
- Screen readers announce once when another user's streamed answer ends.
  The text is the new `ChatLocalizations.answerComplete`, translated in the
  five bundled languages.
- `ChatController.lastContentChangeId`: the message behind the latest
  `contentChanges` notification.
- Key `chatx_streaming_caret` on the caret of a streaming answer.
- The message menu opens from the keyboard on a focused message: Shift+F10
  and the context menu key always, Enter and Space when tapping the message
  does nothing else. Buttons inside a message keep their own keys.
- "Links" entry in the message menu, when `onLinkTap` is set and the message
  has links. It lists each label with its real address
  (`chatx_links_sheet`, `chatx_link_<index>`).
- `ChatLocalizations.spoilerTag` for the tag over hidden spoiler media,
  which was always "Spoiler".
- `ChatMessageAction.id`: menu entries get the key `chatx_menu_<id>`, so
  tests find them in any language. The default entries have IDs such as
  `reply`, `copy` and `delete`.
- `ChatLocalizations.untranslatedFields()` lists the strings of a
  translation that are still English.
- README: a "Team chat" recipe (temporary IDs, server echoes, reactions,
  out-of-order reports, typing timeout and retry), testing tips, and the
  `chatx_reactions_<id>` and `chatx_menu_<id>` keys.

### Fixed

- A single message can no longer freeze the conversation. The markdown
  parser runs in linear time on any input: a 100,000-character line of
  unclosed `**`, `_`, `||`, `[a](` or `#` markers took several seconds or
  more, and 20,000 nested `>` quotes could overflow the stack. Quotes,
  styles and links nest up to 32 levels; deeper markers are shown as text.
  Valid markdown renders as before.
- Streaming answers no longer fill the shared markdown cache with partial
  texts, which pushed real messages out of it.
- Code blocks that are already complete are not highlighted again for each
  streamed token.
- After `setMessages(newConversation: true)`, `ChatView` asks for older
  messages of the new conversation. Before, when the previous conversation
  had reached its oldest message, the new one never loaded its history.
- When `ChatView` gets another controller, it checks whether that
  controller needs older messages, and ignores a page that the previous
  controller was still loading. Before, that page could stop paging for the
  new one.
- Bidi characters in a link label can no longer reorder the real host
  shown after it: labels are cleaned with `ChatTextSanitizer.strip`, and
  the label and the host are isolated.
- The real host of a deceptive link is shown in punycode when it has
  non-ASCII letters (`xn--mbanco-pvf.com`), instead of percent-encoded text.
- `ChatLinkPolicy.isDeceptive` no longer flags a label and a target that
  are the same host in Unicode and in punycode (`españa.es` and
  `xn--espaa-rta.es`).
- `ChatLinkPreviewFetcher` refuses more addresses that reach private
  networks: IPv4-compatible `::a.b.c.d`, NAT64 `64:ff9b::/96` and
  `64:ff9b:1::/48`, 6to4 `2002::/16`, Teredo `2001::/32`, site-local
  `fec0::/10`, `192.0.0.0/24`, the benchmarking range `198.18.0.0/15` and
  the documentation ranges.
- Streamed tokens no longer rebuild the input bar. It now rebuilds only when
  the stop button appears or goes away.
- An open search no longer searches the whole conversation for every
  streamed token.
- The streaming caret is shown when `ChatAiOptions.onTranslate` is set.
- The time, status and "edited" or "scheduled" labels under a bubble wrap
  instead of overflowing at large text sizes on narrow screens.

## 0.3.2 - 2026-12-05

Documentation only. No API or behavior changes.

### Documentation

- The `ChatLinkPreviewFetcher` examples in the README and the dartdoc pass
  `const ChatLinkPreviewFetcher().call` as the resolver. The previous form,
  `const ChatLinkPreviewFetcher()`, works but triggers the
  `implicit_call_tearoffs` lint of `flutter_lints`.

## 0.3.1 - 2026-12-05

Automatic link previews. Without `ChatView.linkPreviews`, previews work as
before.

### Added

- `ChatView.linkPreviews` with `ChatLinkPreviewOptions`: a `resolver` that
  returns the preview of the first `http`/`https` link of a message (links in
  code are skipped), a skeleton while it loads, an in-memory LRU cache that
  asks each link once (`cacheSize`), `onResolved` to store previews,
  `resolveIncoming` to skip other users' messages, and a `builder` that
  replaces the card.
- Preview above the input while typing a link (`showInComposer`,
  `composerDebounce`), with a close button. `OutgoingText.linkPreview` and
  `OutgoingText.linkPreviewDismissed` carry the result to `onSend`.
- `ChatLinkPreviewStyle`: `large`, `compact`, `auto` and `textOnly` layouts,
  colors, radius, text styles, favicon, and `hideUrlWhenAlone`.
- `ChatLinkPreviewFetcher`, an opt-in resolver that downloads pages on the
  device and reads Open Graph and Twitter tags, with a timeout, a byte limit,
  a redirect limit, HTML-only responses and private network blocking. Not
  available on the web. Read its security and privacy notes before using it.
- `ChatLinkPreview.faviconUri`, `imageWidth`, `imageHeight`, `isVideo` and
  `copyWith`.
- `linkPreview` on `ImageMessage` and `VideoMessage`, for their captions.
- `TextMessage.hideLinkPreview` to show no preview for a message.
- Example app: a "Link previews" demo.

## 0.3.0 - 2026-12-05

New optional bubble design and two-way swipe. Existing bubbles and the
default swipe to reply do not change.

### Added

- `ChatView.slideBubble` with `ChatSlideBubbleStyle`: the author name
  inside the bubble (text by default, any widget with `authorBuilder`), a
  stable color per author (`authorColors`), the avatar inside or outside
  (`ChatSlideAvatarPlacement`), solid colors or gradients, text styles,
  outlines, shadows, radius, padding, maximum width, timestamp and status
  colors, and `footerLeadingBuilder` for a widget before the time. Fields
  left `null` use `ChatTheme`.
- `ChatSlideBubble`, the same design as a standalone widget.
- `ChatView.swipeActions` with `ChatSwipeActions`: one action for each
  swipe direction. Only the bubble moves, the icon follows its edge, and
  the bubble slides back with `snapCurve` (`Curves.easeOut` by default).
  Threshold, maximum offset, duration, haptics and icon size are
  configurable. It replaces `swipeAction` when set, and works with any
  bubble design and with right-to-left layouts.
- `ChatSwipeAction.color` for the icon color.
- `MessageStatusIcon.readColor` for the color of the `read` state.
- Example app: a "Slide bubble" demo.

## 0.2.4 - 2026-12-02

Documentation only. No API or behavior changes.

### Documentation

- New README guide for system messages: `SystemMessage`,
  `ChatTheme.systemMessageTextStyle` and `systemMessageBuilder`.
- README examples for forwarding, drafts (`initialDraft` and
  `composer.draft`), jump to date (`scrollToDate`), hover actions and
  `controller.watch(id)`.
- Option groups: an example that combines `ai`, `media`, `moderation` and
  `contentCallbacks`, and a table of the other `ChatView` options with their
  defaults.
- Builders: the arguments of every builder, with examples for
  `bubbleBuilder`, avatars, day labels, the typing indicator, the scroll
  button and the empty state.
- Snippets for voice transcripts and answer versions now show the option
  group they belong to.
- Dartdoc of `LocationMessage` and `ChatWordFilter` points at
  `ChatBuilders.locationMapBuilder` and `ChatModerationOptions.wordFilter`.

## 0.2.3 - 2026-11-25

Fixes for issues reported while integrating chatx 0.2.2 in an app.

### Fixed

- Tapping a link now opens it. The tap handler was on a parent text span,
  and Flutter only delivers taps to the span that holds the text, so links
  in messages did nothing when tapped. Mentions inside a link label now open
  the link.
- Screen readers announce a link as one link even when its label mixes
  styles, mentions, code or a search highlight. It used to be read as
  several links.

### Security

- Markdown links whose label looks like a different address, such as
  `[bank.com](https://evil.com)`, show the real host after the label:
  `bank.com (evil.com)`. New `ChatLinkPolicy.revealDeceptiveTargets`
  (default `true`) and `ChatLinkPolicy.isDeceptive`.
- User names no longer render bidirectional overrides and invisible
  characters, which allowed reversed or look-alike names. New
  `ChatTextSanitizer` with `strip` and `isolate`. `strip` also removes
  Unicode tag characters, except inside flag emoji such as 🏴󠁧󠁢󠁥󠁮󠁧󠁿.
- `ChatView.textSanitizer` cleans message text on display, for example
  with `ChatTextSanitizer.strip`, including reply quotes, the pinned banner
  and the menu preview. Off by default.
- `ChatView.onCopyText` replaces every built-in clipboard write: the "Copy
  text" action, the selection bar, AI answer copy and code blocks. Use it to
  mark copied text as sensitive or clear it later.
  `ChatMessageAction.copyText` and `ChatText` accept the same hook.
- `ChatView.inputMaxLength` caps the composer. The emoji picker respects
  `ChatInput.maxLength` too.
- `ChatText.clearCache()` drops parsed message text from the shared
  markdown cache, for example on logout.

## 0.2.2 - 2026-11-21

### Fixed

- Long conversations open at the first unread message, with the "New
  messages" line in view. The jump used to snap back to the bottom.
- Mentions of the current user are highlighted even when they are not in
  `mentionableUsers`.

## 0.2.1 - 2026-11-21

### Changed

- Reactions under a bubble are grouped in one pill with the three most used
  emoji and the total. Tapping it opens a sheet with every reaction, where
  the user adds or removes theirs.
- The message menu keeps the bubble that opened it in view. The chat behind
  blurs and the bubble stays sharp on top. A popup sits next to the bubble
  with a pointer toward it, and the bubble moves when the menu fits neither
  above nor below. With the bottom sheet, the bubble rises above the sheet.
  Bubbles taller than 40% of the screen stay in place and the menu shows a
  preview of the message instead.

### Added

- `ChatLocalizations.reactions`, the title of the reactions sheet.
- Example app: "All features", one conversation with every feature on, and
  a catalog of 60 small working demos, one per feature.

### Fixed

- Thread summaries and countdowns no longer overflow on narrow screens or
  with large text.

## 0.2.0 - 2026-11-21

Architecture review before 1.0. This release breaks the API on purpose;
see "Migrating from 0.1" below.

### Breaking changes

- `ChatView.onSend` replaces `onSendMessage`, `onEditMessage`,
  `onSendAttachments`, `onSendSticker`, `onScheduleMessage` and
  `onSendScheduledNow`. It receives a sealed `ChatOutgoing`: `OutgoingText`
  (text, prompts, quick replies and scheduled messages), `OutgoingAttachments`,
  `OutgoingSticker`, `OutgoingEdit` and `OutgoingScheduledNow`.
  `sendFeatures` turns on the UI of each feature beyond plain text.
- `ChatView` options moved into five groups: `builders` (`ChatBuilders`), `ai`
  (`ChatAiOptions`), `moderation` (`ChatModerationOptions`), `media`
  (`ChatMediaOptions`) and `contentCallbacks` (`ChatContentCallbacks`).
- The draft, reply, edit and attachments moved from `ChatController` to
  `ChatController.composer` (`ChatComposerController`).
- The `copyWith` of each message type no longer takes the shared fields
  (`status`, `replyToId`, `reactions`, `thread`, `receipts`, `forwardedFrom`,
  `expiresAt`, `deletedAt`, `scheduledFor`, `metadata`). Pass a `meta`, or use
  `copyWithMeta` or `withMeta`. `copyWithMeta` now returns a `ChatMessage`.
- `TextMessage.versions` is a `List<ChatAnswerVersion>` instead of a
  `List<String>`.
- `ChatRole` is defined in `chat_user.dart`. Code that imports
  `package:chatx/chatx.dart` is not affected.
- Removed `ChatSendCallback`, `ChatEditCallback`, `ChatScheduleCallback` and
  `ChatAttachmentsCallback`.

### Added

- `ChatMessageMeta`: the shared fields of a message as one value
  (`message.meta`), with `withMeta` to apply it and keep the message type.
- `ChatBuilders.customMessageBuilders`: a builder per `CustomMessage.type`.
  The set of built-in message types is fixed from 1.0, so new kinds of
  content arrive as custom messages and your `switch`es keep compiling.
- `ChatAnswerVersion`: earlier answers keep their reasoning, tool calls and
  sources, and are shown with them.
- Partial languages: every `ChatLocalizations` string defaults to English,
  so a custom language only sets what it translates.
- `ChatController.setMessages(messages, newConversation: true)` also clears
  the reply, edit, typing users, attachments and draft.
- `ChatController.contentChanges` notifies when a message changes without a
  structural change.
- `clearReplyToId`, `clearForwardedFrom` and `clearMetadata` flags.

### Fixed

- `setMessages` cancels a reply or edit whose message is gone, and the input
  shows a draft changed from outside.
- Reply quotes and the pinned banner follow edits and deletion of the
  original message.
- Calling the controller after `dispose` (for example from a late backend
  callback) no longer throws.
- `onSendQueued` fires once per reconnection when several views share a
  controller.
- Search results follow edited and streamed messages.
- A regenerated answer no longer inherits the reasoning of the previous one.
- Stickers sent while replying carry the message being replied to.

### Performance

- Messages are indexed by ID: lookups are O(1) and positions are found by
  binary search instead of scanning the conversation.
- Pages of history are merged in one pass instead of one insert per message.
- Search parses the markdown of each message version once.
- Rebuilding the parent of `ChatView` no longer walks every message.

### Migrating from 0.1

```dart
// 0.1
ChatView(
  onSendMessage: (text, replyTo) => send(text, replyTo),
  onEditMessage: (message, text) => edit(message, text),
  onRegenerate: regenerate,
  readOnly: !isAdmin,
  imageProviderBuilder: provider,
);
controller.startReply(message);
message.copyWith(status: MessageStatus.sent);

// 0.2
ChatView(
  onSend: (outgoing) => switch (outgoing) {
    OutgoingText(:final text, :final replyTo) => send(text, replyTo),
    OutgoingEdit(:final message, :final text) => edit(message, text),
    _ => null,
  },
  sendFeatures: const {ChatSendFeature.edit},
  ai: ChatAiOptions(onRegenerate: regenerate),
  moderation: ChatModerationOptions(readOnly: !isAdmin),
  builders: ChatBuilders(imageProviderBuilder: provider),
);
controller.composer.startReply(message);
message.copyWithMeta(status: MessageStatus.sent);
```

## 0.1.1 - 2026-11-21

Documentation only. No code changes.

- Recipes for Firebase Cloud Firestore, Supabase, WebSockets and LLM
  streaming with server-sent events.
- New "Testing your chat" and "Performance" sections.
- More FAQ answers.
- Library overview in the API reference listing the main classes.

## 0.1.0 - 2026-11-21

Initial release.

- `ChatView`: complete conversation screen with message list and input bar.
- `ChatController`: sorted message store with per-message updates, so status
  changes and streamed text rebuild only one bubble.
- Message types: `TextMessage`, `SystemMessage` and `CustomMessage`.
- Built-in markdown subset with safe, policy-filtered links (`ChatLinkPolicy`).
- Streaming messages with `appendText` and `completeStream`.
- Delivery status (`sending`, `sent`, `delivered`, `read`, `failed`) with retry.
- Replies: swipe a bubble to reply (`ChatSwipeAction`), reply banner above the
  input, quotes inside bubbles that jump to the original message.
- Message menu as a bottom sheet or popup (`ChatMessageMenuStyle`), opened by
  long press or tap (`ChatMessageMenuTrigger`), with built-in Reply, Copy,
  Edit and Delete entries.
- Emoji reactions (`ChatReaction`, `ChatController.toggleReaction`) with
  quick picker and tappable chips.
- Editing (`onEditMessage`, `ChatController.editText`) with an edit banner.
- Bubble shape with tail (`ChatBubbleTail`, `ChatBubbleBorder`), elevation and
  outline.
- "New messages" separator (`firstUnreadMessageId`) and large emoji-only
  messages.
- `ImageMessage` with grid layout, full-screen zoomable viewer, upload
  progress and spoiler blur; `imageProviderBuilder` for custom loading.
- `FileMessage` with type icons, size and upload progress.
- `VoiceMessage` with waveform and playback driven by `ChatVoicePlayback`,
  and press-and-hold recording with slide to cancel in `ChatInput`.
- `PollMessage` with animated results and `ChatController.votePoll`.
- `CountdownMessage` for announcements with a live countdown.
- Link preview cards (`ChatLinkPreview`) and inline `||spoilers||`.
- Mentions with suggestions in the input (`mentionableUsers`).
- Search (`ChatSearchController`, `ChatSearchBar`) with highlighted matches.
- Multi-selection with a selection bar (`ChatSelectionAction`).
- Pinned messages banner (`ChatController.pin`) and a floating date while
  scrolling.
- `ChatController.scrollToMessage`.
- `SurveyMessage`: multi-question surveys (choice, rating, NPS, text)
  answered step by step, with `onSurveySubmit` and `recordSurveyResponse`.
- Bot `buttons` and `quickReplies` on `TextMessage`.
- Threads (`ChatThreadSummary`, `onThreadTap`, `ChatView.threadRoot`).
- Read receipts (`ChatReadReceipt`) with "Seen by" and a message info sheet.
- Forwarding (`forwardedFrom`, `onForwardMessages`).
- Disappearing messages (`expiresAt`).
- Drafts kept by `ChatController.draft`.
- `ChatHeader` with presence, last seen, members and typing.
- `ChatEmojiPicker` in the input and for reactions.
- Typing indicator, day separators, author grouping and avatars.
- Infinite history with `onLoadMore`, including error and retry state.
- Scroll-to-bottom button with unread counter.
- Long-press actions menu with `ChatMessageAction`.
- Theming through `ChatTheme`, derived from Material 3 by default, with
  automatic dark mode.
- Builders to replace bubbles, avatars, input, separators, typing indicator,
  scroll button, loader and empty state.
- AI controls: `ChatUser.isBot`, copy, 👍/👎 (`onFeedback`), regenerate,
  stop button while streaming (`onStopGenerating`).
- Syntax-highlighted code blocks with a copy button, and markdown tables.
- Message translation (`onTranslate`) with a toggle to the original.
- `LocationMessage` (live location), `EventMessage` with RSVP
  (`ChatController.setRsvp`), `ContactMessage` and `StickerMessage` with
  sticker packs in the emoji picker.
- Delete for everyone (`markDeleted`), edit history (`editHistory`) and
  scheduled messages (`scheduledFor`, long press on send).
- Read-only channels, slow mode, report, block, saved messages
  (`toggleSaved`) and `ChatWordFilter`.
- Strings in English, Spanish, Portuguese, French and German, overridable
  through `ChatLocalizations`. Emoji search in English and Spanish.
- AI transparency: `ChatReasoning`, `ChatToolCall`, `ChatSource`, answer
  versions (`ChatController.startRegeneration`) and `suggestedPrompts`.
- Attachment tray (`onAttach`, `onSendAttachments`,
  `ChatController.addAttachments`), keyboard images, markdown formatting
  from the selection menu and shortcuts, ↑ to edit, Esc to cancel.
- Hover actions and right-click menu for mouse users.
- Offline support: `connectionState`, `MessageStatus.queued` and
  `onSendQueued`.
- `VideoMessage`, voice transcripts (`onTranscribe`), `ChecklistMessage`,
  `ProductMessage`, `PaymentMessage` and `CallMessage`.
- `ChatUser.role` badges, `ChatMemberList`, `ChatUserProfile` and
  `ChatMediaGallery`.
- Unread mention jumps and jump to date (`ChatController.scrollToDate`).
- Accessibility guideline tests at 1x and 2x text size.
- Works in apps built on `material_ui` through `MaterialUiCompatibilityBridge`.
- Zero dependencies besides the Flutter SDK. Supports Android, iOS, web,
  macOS, Windows and Linux.
