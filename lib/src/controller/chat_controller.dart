import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../markdown/markdown_parser.dart';
import '../models/chat_message.dart';
import '../models/chat_outgoing.dart';
import '../models/chat_reaction.dart';
import '../models/chat_user.dart';
import '../models/message_status.dart';

part 'chat_composer_controller.dart';

/// Holds the messages and typing state of one conversation.
///
/// chatx never talks to a backend. Your code feeds the controller from any
/// source (REST, WebSocket, Firebase, Supabase, a local database...) and the
/// `ChatView` reacts.
///
/// Messages are kept sorted by [ChatMessage.createdAt], oldest first.
/// Messages with the same timestamp keep their insertion order.
///
/// ## Two kinds of notifications
///
/// To keep large conversations smooth, the controller separates changes into:
///
/// * **Structural changes** (insert, remove, reorder, replace all). These call
///   the listeners registered with [addListener] and rebuild the list.
/// * **Content changes** of a single message (new status, edited or streamed
///   text). These only notify the listenable returned by [watch] for that
///   message, so only its bubble rebuilds.
///
/// Call [dispose] when the conversation is no longer shown. After that,
/// every method does nothing and returns `false`, so late backend
/// callbacks are safe.
class ChatController extends ChangeNotifier {
  /// Creates a controller, optionally pre-filled with [messages].
  ///
  /// Throws an [ArgumentError] if two messages share an ID.
  ChatController({
    Iterable<ChatMessage> messages = const [],
    String initialDraft = '',
    this.removeExpiredMessages = true,
    this.typingTimeout,
  }) : composer = ChatComposerController(initialDraft: initialDraft) {
    _addAllSorted(messages);
    _messages.forEach(_scheduleExpiry);
  }

  /// Whether messages are removed automatically when their
  /// [ChatMessage.expiresAt] passes.
  final bool removeExpiredMessages;

  /// How long a user stays in [typingUsers] after the last
  /// `setTyping(user, isTyping: true)`.
  ///
  /// Set it so the indicator goes away by itself when a "stopped typing"
  /// event is lost, for example `Duration(seconds: 10)`, and call
  /// `setTyping` again while the user keeps typing. When `null`, the
  /// default, the user stays until `setTyping(user, isTyping: false)`.
  final Duration? typingTimeout;
  final Map<String, Timer> _typingTimers = {};

  // Temporary ID -> final ID, from [replaceId].
  final Map<String, String> _aliases = {};
  // Final ID -> temporary ID, from [replaceId].
  final Map<String, String> _previousIds = {};

  /// The input bar state of this conversation: draft, reply, edit and
  /// attachments. Disposed with this controller.
  final ChatComposerController composer;

  final Map<String, Timer> _expiryTimers = {};
  // Same messages as _messages, by ID. Every entry is identical to the one
  // in the list, which lets _indexOf find it by binary search.
  final Map<String, ChatMessage> _byId = {};
  // Lowercase plain text for search, valid while the message is identical.
  final Map<String, (ChatMessage, String)> _searchText = {};
  bool _disposed = false;
  int _structureRevision = 0;

  /// Changes whenever messages are inserted anywhere but at the end,
  /// removed or reordered. Appending newer messages keeps it unchanged.
  ///
  /// `ChatView` uses it to update long conversations incrementally.
  int get structureRevision => _structureRevision;

  int _conversationRevision = 0;

  /// Changes whenever [setMessages] runs with `newConversation: true`.
  ///
  /// `ChatView` uses it to start loading the older messages of the new
  /// conversation.
  int get conversationRevision => _conversationRevision;

  final List<ChatMessage> _messages = [];
  late final UnmodifiableListView<ChatMessage> _messagesView =
      UnmodifiableListView(_messages);
  final Map<String, ValueNotifier<ChatMessage>> _watchers = {};
  final ValueNotifier<List<ChatUser>> _typingUsers =
      ValueNotifier<List<ChatUser>>(const []);
  final ValueNotifier<List<String>> _pinnedIds =
      ValueNotifier<List<String>>(const []);
  final ValueNotifier<Set<String>> _savedIds =
      ValueNotifier<Set<String>>(const {});
  final ValueNotifier<Set<String>> _selectedIds =
      ValueNotifier<Set<String>>(const {});
  final _Signal _contentChanges = _Signal();
  final StreamController<ChatScrollRequest> _scrollRequests =
      StreamController<ChatScrollRequest>.broadcast();

  /// Notifies when the content of a message changes without a structural
  /// change: new status, edited or streamed text, reactions...
  ///
  /// Listeners registered with [addListener] are not called for these
  /// changes. Listen to both to react to every change, or use [watch] for
  /// a single message.
  Listenable get contentChanges => _contentChanges;

  /// The ID of the message whose content changed last, as reported by
  /// [contentChanges]. Read it in a [contentChanges] listener to skip
  /// work for messages you do not care about.
  ///
  /// `null` when one notification covers several messages, as after
  /// [upsertAll]: then any message may have changed.
  String? get lastContentChangeId => _contentChanges.id;

  /// All messages, oldest first. The list is a read-only live view.
  List<ChatMessage> get messages => _messagesView;

  /// Whether the conversation has no messages.
  bool get isEmpty => _messages.isEmpty;

  /// Number of messages in the conversation.
  int get length => _messages.length;

  /// Users that are currently typing, in the order they started.
  ValueListenable<List<ChatUser>> get typingUsers => _typingUsers;

  /// IDs of pinned messages, oldest pin first. `ChatView` shows a banner for
  /// them at the top of the list.
  ValueListenable<List<String>> get pinnedIds => _pinnedIds;

  /// IDs of messages the current user saved (bookmarked).
  ValueListenable<Set<String>> get savedIds => _savedIds;

  /// IDs of the messages selected in selection mode.
  ValueListenable<Set<String>> get selectedIds => _selectedIds;

  /// Messages waiting for the network, oldest first.
  List<ChatMessage> get queuedMessages => [
        for (final m in _messages)
          if (m.status == MessageStatus.queued) m,
      ];

  /// Whether selection mode is active (at least one message selected).
  bool get isSelecting => _selectedIds.value.isNotEmpty;

  /// Requests from [scrollToMessage]. `ChatView` listens to this stream.
  Stream<ChatScrollRequest> get scrollRequests => _scrollRequests.stream;

  /// Returns the message with [id], or `null` if there is none.
  ///
  /// After [replaceId], the temporary ID finds the message too.
  ChatMessage? messageById(String id) => _byId[id] ?? _byId[_aliases[id]];

  /// Whether a message with [id] exists.
  bool contains(String id) => messageById(id) != null;

  /// The ID that [id] became through [replaceId], or [id] itself.
  String resolveId(String id) =>
      _byId.containsKey(id) ? id : _aliases[id] ?? id;

  /// The temporary ID the message with [id] had before [replaceId], if
  /// any. `ChatView` uses it to keep showing the message in place.
  String? previousIdOf(String id) => _previousIds[id];

  /// Adds [message] at the position given by its [ChatMessage.createdAt].
  ///
  /// Throws an [ArgumentError] if a message with the same ID already exists.
  /// Use [upsert] when the message may already be present, for example when
  /// your backend echoes back a message you inserted optimistically.
  void insert(ChatMessage message) {
    if (_disposed) return;
    _ensureNew(message.id);
    _insertSorted(message);
    _scheduleExpiry(message);
    notifyListeners();
  }

  /// Adds several messages at once, for example a page of older history.
  ///
  /// Notifies listeners a single time. Throws an [ArgumentError] if any ID is
  /// already present or repeated. When a page can overlap messages that
  /// arrived in real time, use [upsertAll].
  void insertAll(Iterable<ChatMessage> messages) {
    if (_disposed) return;
    final list = messages.toList(growable: false);
    if (list.isEmpty) return;
    _addAllSorted(list);
    list.forEach(_scheduleExpiry);
    notifyListeners();
  }

  /// Inserts or replaces several messages at once.
  ///
  /// Use it for pages of history that can overlap messages already shown,
  /// for example one that arrived in real time while the page loaded, and
  /// for resyncs after a reconnection.
  ///
  /// A message whose ID is already present replaces the existing message,
  /// as [update] does; the others are inserted in time order. When
  /// [messages] repeats an ID, the last one wins. Listeners are notified a
  /// single time.
  ///
  /// Returns the number of messages that were inserted.
  int upsertAll(Iterable<ChatMessage> messages) {
    if (_disposed) return 0;
    final latest = <String, ChatMessage>{};
    for (final message in messages) {
      latest[message.id] = message;
    }
    if (latest.isEmpty) return 0;

    final added = <ChatMessage>[];
    final moved = <String>{};
    final changed = <ChatMessage>[];
    for (final message in latest.values) {
      final old = _byId[message.id];
      if (old == null) {
        added.add(message);
        continue;
      }
      if (old == message) continue;
      changed.add(message);
      final structural = old.runtimeType != message.runtimeType ||
          old.author.id != message.author.id ||
          old.createdAt != message.createdAt;
      if (structural) {
        moved.add(message.id);
        added.add(message);
      } else {
        _messages[_indexOf(message.id)] = message;
        _byId[message.id] = message;
      }
    }
    if (moved.isNotEmpty) {
      _messages.removeWhere((m) => moved.contains(m.id));
      _structureRevision++;
    }
    _mergeSorted(added);

    for (final message in added) {
      if (!moved.contains(message.id)) _scheduleExpiry(message);
    }
    for (final message in changed) {
      _watchers[message.id]?.value = message;
      _scheduleExpiry(message);
    }
    if (changed.any((m) => m.id == composer.replyingTo.value?.id)) {
      composer._sync(messageById);
    }
    if (added.isNotEmpty) {
      notifyListeners();
    } else if (changed.isNotEmpty) {
      // One notification for many messages: name it only when it is one.
      _contentChanges.notify(changed.length == 1 ? changed.single.id : null);
    }
    return added.length - moved.length;
  }

  /// Inserts [message], or replaces the existing message with the same ID.
  ///
  /// Returns `true` when the message was inserted, `false` when it replaced
  /// an existing one.
  bool upsert(ChatMessage message) {
    if (_disposed) return false;
    if (update(message)) return false;
    _insertSorted(message);
    _scheduleExpiry(message);
    notifyListeners();
    return true;
  }

  /// Replaces the message that has the same ID as [message].
  ///
  /// Returns `false` and does nothing if no such message exists.
  ///
  /// When only the content changes (text, status, metadata), only the
  /// bubble of this message rebuilds. When the author, the type or
  /// [ChatMessage.createdAt] changes, the list is rebuilt and reordered.
  bool update(ChatMessage message) {
    if (_disposed) return false;
    final index = _indexOf(message.id);
    if (index == -1) return false;
    final old = _messages[index];
    if (old == message) return true;

    final structural = old.runtimeType != message.runtimeType ||
        old.author.id != message.author.id ||
        old.createdAt != message.createdAt;
    if (structural) {
      _messages.removeAt(index);
      _insertSorted(message);
      _structureRevision++;
    } else {
      _messages[index] = message;
      _byId[message.id] = message;
    }
    _watchers[message.id]?.value = message;
    if (composer.replyingTo.value?.id == message.id) {
      composer._sync(messageById);
    }
    if (old.expiresAt != message.expiresAt) _scheduleExpiry(message);
    if (structural) {
      notifyListeners();
    } else {
      _contentChanges.notify(message.id);
    }
    return true;
  }

  /// Sets the [MessageStatus] of the message with [id].
  ///
  /// Delivery reports can arrive out of order, so the status only moves
  /// forward: queued or sending, then sent, delivered and read. A late
  /// report that would move it back, such as `sent` after `delivered`, is
  /// ignored. `failed` is accepted until the message is delivered, and a
  /// failed message can go back to queued or sending to retry. Pass
  /// [force] to set any status.
  ///
  /// Returns `false` if the message does not exist or the change was
  /// ignored.
  bool updateStatus(String id, MessageStatus? status, {bool force = false}) {
    final message = messageById(id);
    if (message == null) return false;
    if (!force && !_canMoveStatus(message.status, status)) return false;
    return update(message.withStatus(status));
  }

  static int _statusRank(MessageStatus status) => switch (status) {
        MessageStatus.queued || MessageStatus.sending => 0,
        MessageStatus.sent => 1,
        MessageStatus.delivered => 2,
        MessageStatus.read => 3,
        MessageStatus.failed => -1,
      };

  static bool _canMoveStatus(MessageStatus? from, MessageStatus? to) {
    if (from == null || to == null || from == to) return true;
    if (from == MessageStatus.failed) return true;
    if (to == MessageStatus.failed) {
      return _statusRank(from) < _statusRank(MessageStatus.delivered);
    }
    return _statusRank(to) >= _statusRank(from);
  }

  /// Appends [delta] to the text of the streaming [TextMessage] with [id].
  ///
  /// Designed for streamed responses: only that bubble rebuilds.
  ///
  /// Tokens that arrive late are dropped: after [completeStream], and, when
  /// you pass [version], after [startRegeneration] began another answer.
  /// Read `message.versions.length` when a stream starts and pass it as
  /// [version] for every token of that stream.
  ///
  /// Returns `false` if the message does not exist, is not a streaming
  /// [TextMessage], or [version] belongs to an earlier answer.
  bool appendText(String id, String delta, {int? version}) {
    final message = messageById(id);
    if (message is! TextMessage || !message.isStreaming) return false;
    if (version != null && version != message.versions.length) return false;
    if (delta.isEmpty) return true;
    return update(message.copyWith(text: message.text + delta));
  }

  /// Marks the streamed [TextMessage] with [id] as complete.
  ///
  /// Optionally sets its [status] and replaces its whole [text], which is
  /// useful when the server sends a final, normalized version.
  bool completeStream(String id, {MessageStatus? status, String? text}) {
    final message = messageById(id);
    if (message is! TextMessage) return false;
    return update(
      message.copyWith(
        isStreaming: false,
        text: text,
        meta: status == null ? null : message.meta.copyWith(status: status),
      ),
    );
  }

  /// Replaces the text of the [TextMessage] with [id] and marks it as edited.
  ///
  /// Returns `false` if the message does not exist or is not a [TextMessage].
  bool editText(String id, String text, {DateTime? editedAt}) {
    final message = messageById(id);
    if (message is! TextMessage) return false;
    if (message.text == text) return true;
    final previous = ChatEdit(
      text: message.text,
      at: message.editedAt ?? message.createdAt,
    );
    return update(
      message.copyWith(
        text: text,
        editedAt: editedAt ?? DateTime.now(),
        editHistory: List.unmodifiable([...message.editHistory, previous]),
      ),
    );
  }

  /// Adds or removes the reaction [emoji] of [userId] on the message with
  /// [id], whatever its current state.
  ///
  /// Unlike [toggleReaction], calling it twice with the same values changes
  /// nothing, so a server event can confirm a reaction the user already
  /// added. Returns `false` if the message does not exist.
  bool setReaction(
    String id,
    String emoji,
    String userId, {
    required bool reacted,
  }) {
    final message = messageById(id);
    if (message == null) return false;
    final current = message.reactions
        .where((r) => r.emoji == emoji)
        .firstOrNull
        ?.hasUser(userId);
    if ((current ?? false) == reacted) return true;
    return toggleReaction(id, emoji, userId);
  }

  /// Replaces every reaction of the message with [id], for example with
  /// the state your server sends.
  ///
  /// Reactions without users are dropped. Returns `false` if the message
  /// does not exist.
  bool setReactions(String id, List<ChatReaction> reactions) {
    final message = messageById(id);
    if (message == null) return false;
    return update(
      message.withReactions(
        List.unmodifiable(reactions.where((r) => r.userIds.isNotEmpty)),
      ),
    );
  }

  /// Gives the message with [oldId] the ID [newId], for example the final
  /// ID your server assigned to a message sent with a temporary one.
  ///
  /// Afterwards [messageById], [watch] and replies whose `replyToId` is
  /// [oldId] still find the message, including pages loaded later. Pins,
  /// selection, saved messages and the reply in progress follow it.
  ///
  /// Returns `false` if no message has [oldId], or another message already
  /// has [newId].
  bool replaceId(String oldId, String newId) {
    if (_disposed) return false;
    if (oldId == newId) return _byId.containsKey(oldId);
    final old = _byId[oldId];
    if (old == null || _byId.containsKey(newId)) return false;
    final index = _indexOf(oldId);
    final message = old.withId(newId);
    _messages[index] = message;
    _byId
      ..remove(oldId)
      ..[newId] = message;
    _aliases.updateAll((_, target) => target == oldId ? newId : target);
    _aliases[oldId] = newId;
    final first = _previousIds.remove(oldId) ?? oldId;
    _previousIds[newId] = first;
    _searchText.remove(oldId);
    _expiryTimers.remove(oldId)?.cancel();
    _scheduleExpiry(message);

    List<String> renamed(Iterable<String> ids) =>
        [for (final id in ids) id == oldId ? newId : id];
    if (_pinnedIds.value.contains(oldId)) {
      _pinnedIds.value = List.unmodifiable(renamed(_pinnedIds.value));
    }
    if (_selectedIds.value.contains(oldId)) {
      _selectedIds.value = Set.unmodifiable(renamed(_selectedIds.value));
    }
    if (_savedIds.value.contains(oldId)) {
      _savedIds.value = Set.unmodifiable(renamed(_savedIds.value));
    }
    final watcher = _watchers.remove(oldId);
    if (watcher != null) {
      _watchers[newId] = watcher;
      watcher.value = message;
    }
    composer._sync(messageById);
    _structureRevision++;
    notifyListeners();
    return true;
  }

  /// Adds the reaction [emoji] of [userId] to the message with [id], or
  /// removes it if that user already reacted with it.
  ///
  /// Returns `false` if the message does not exist.
  bool toggleReaction(String id, String emoji, String userId) {
    final message = messageById(id);
    if (message == null) return false;
    final reactions = [...message.reactions];
    final index = reactions.indexWhere((r) => r.emoji == emoji);
    if (index == -1) {
      reactions.add(ChatReaction(emoji: emoji, userIds: [userId]));
    } else {
      final current = reactions[index];
      final userIds = current.hasUser(userId)
          ? [
              for (final u in current.userIds)
                if (u != userId) u
            ]
          : [...current.userIds, userId];
      if (userIds.isEmpty) {
        reactions.removeAt(index);
      } else {
        reactions[index] = ChatReaction(emoji: emoji, userIds: userIds);
      }
    }
    return update(message.withReactions(List.unmodifiable(reactions)));
  }

  /// Records the vote of [userId] for [optionId] in the [PollMessage] with
  /// [id], or removes it if that user already chose the option.
  ///
  /// In single-answer polls, a new vote replaces the previous one. Returns
  /// `false` if the message is not an open poll or the option does not
  /// exist.
  bool votePoll(String id, String optionId, String userId) {
    final poll = messageById(id);
    if (poll is! PollMessage || poll.isClosed) return false;
    if (!poll.options.any((o) => o.id == optionId)) return false;
    final options = [
      for (final option in poll.options)
        if (option.id == optionId)
          option.withVoters(
            option.voterIds.contains(userId)
                ? [
                    for (final v in option.voterIds)
                      if (v != userId) v
                  ]
                : [...option.voterIds, userId],
          )
        else if (!poll.allowsMultipleAnswers &&
            option.voterIds.contains(userId))
          option.withVoters(
            [
              for (final v in option.voterIds)
                if (v != userId) v
            ],
          )
        else
          option,
    ];
    return update(poll.copyWith(options: List.unmodifiable(options)));
  }

  /// Records that [userId] answered the [SurveyMessage] with [id].
  ///
  /// Returns `false` if the message is not a survey.
  bool recordSurveyResponse(String id, String userId) {
    final survey = messageById(id);
    if (survey is! SurveyMessage) return false;
    if (survey.hasResponded(userId)) return true;
    return update(
      survey.copyWith(
        respondentIds: List.unmodifiable([...survey.respondentIds, userId]),
      ),
    );
  }

  /// Records the answer of [userId] to the [EventMessage] with [id]. Pass
  /// `null` to remove it. Returns `false` if the message is not an event.
  bool setRsvp(String id, String userId, ChatRsvp? rsvp) {
    final event = messageById(id);
    if (event is! EventMessage) return false;
    final rsvps = Map<String, ChatRsvp>.of(event.rsvps);
    if (rsvp == null) {
      rsvps.remove(userId);
    } else {
      rsvps[userId] = rsvp;
    }
    return update(event.copyWith(rsvps: Map.unmodifiable(rsvps)));
  }

  /// Checks or unchecks the item [itemId] of the [ChecklistMessage] with
  /// [id] on behalf of [userId]. Returns `false` if there is no such item.
  bool toggleChecklistItem(String id, String itemId, String userId) {
    final list = messageById(id);
    if (list is! ChecklistMessage) return false;
    final index = list.items.indexWhere((item) => item.id == itemId);
    if (index == -1) return false;
    final item = list.items[index];
    final items = [...list.items]..[index] = ChecklistItem(
        id: item.id,
        text: item.text,
        doneBy: item.isDone ? null : userId,
      );
    return update(list.copyWith(items: List.unmodifiable(items)));
  }

  /// Prepares the [TextMessage] with [id] for a new answer: keeps the
  /// current answer, with its reasoning, tools and sources, in `versions`,
  /// clears them and the feedback and marks the message as streaming. Then stream the new answer with [appendText].
  bool startRegeneration(String id) {
    final message = messageById(id);
    if (message is! TextMessage) return false;
    return update(
      message.copyWith(
        text: '',
        isStreaming: true,
        clearFeedback: true,
        versions: List.unmodifiable([
          ...message.versions,
          if (message.text.isNotEmpty) ChatAnswerVersion.of(message),
        ]),
        clearReasoning: true,
        toolCalls: const [],
        sources: const [],
      ),
    );
  }

  /// Marks the message with [id] as deleted for everyone. The view shows a
  /// placeholder; your backend should stop sending its content.
  bool markDeleted(String id, {DateTime? at}) {
    final message = messageById(id);
    if (message == null) return false;
    return update(message.copyWithMeta(deletedAt: at ?? DateTime.now()));
  }

  /// Saves the message with [id], or removes it from the saved messages.
  void toggleSaved(String id) {
    if (_disposed) return;
    if (!contains(id)) return;
    final saved = {..._savedIds.value};
    if (!saved.remove(id)) saved.add(id);
    _savedIds.value = Set.unmodifiable(saved);
  }

  /// Whether the message with [id] is saved.
  bool isSaved(String id) => _savedIds.value.contains(id);

  /// Pins the message with [id]. Returns `false` if it does not exist.
  bool pin(String id) {
    if (_disposed) return false;
    if (!contains(id)) return false;
    if (!_pinnedIds.value.contains(id)) {
      _pinnedIds.value = List.unmodifiable([..._pinnedIds.value, id]);
    }
    return true;
  }

  /// Unpins the message with [id].
  void unpin(String id) {
    if (_disposed) return;
    if (!_pinnedIds.value.contains(id)) return;
    _pinnedIds.value = List.unmodifiable([..._pinnedIds.value]..remove(id));
  }

  /// Whether the message with [id] is pinned.
  bool isPinned(String id) => _pinnedIds.value.contains(id);

  /// Adds the message with [id] to the selection, or removes it if it is
  /// already selected. Selecting the first message enters selection mode.
  void toggleSelection(String id) {
    if (_disposed) return;
    if (!contains(id)) return;
    final selected = {..._selectedIds.value};
    if (!selected.remove(id)) selected.add(id);
    _selectedIds.value = Set.unmodifiable(selected);
  }

  /// Leaves selection mode.
  void clearSelection() {
    if (_disposed) return;
    if (_selectedIds.value.isNotEmpty) _selectedIds.value = const {};
  }

  /// The selected messages, oldest first.
  List<ChatMessage> get selectedMessages {
    final ids = _selectedIds.value;
    return [
      for (final m in _messages)
        if (ids.contains(m.id)) m
    ];
  }

  /// Asks `ChatView` to scroll to the message with [id] and, when
  /// [highlight] is `true`, to flash it.
  ///
  /// Does nothing after [dispose], so late backend callbacks are safe.
  void scrollToMessage(String id, {bool highlight = true}) {
    if (_scrollRequests.isClosed || !contains(id)) return;
    _scrollRequests.add(ChatScrollRequest(resolveId(id), highlight: highlight));
  }

  /// Scrolls to the first message sent on or after [date] (compared by
  /// day), or to the newest one when [date] is later than every message.
  /// Returns `false` when the conversation is empty.
  bool scrollToDate(DateTime date) {
    if (_messages.isEmpty) return false;
    final day = DateTime(date.year, date.month, date.day);
    final target = _messages.firstWhere(
      (m) => !m.createdAt.toLocal().isBefore(day),
      orElse: () => _messages.last,
    );
    scrollToMessage(target.id);
    return true;
  }

  /// IDs of messages whose text contains [query], ignoring case and
  /// markdown, newest first. Looks at text, captions, file names, poll
  /// questions and options, and countdown titles.
  ///
  /// A message that is still streaming is not searched until
  /// [completeStream] ends it: its text changes with every token.
  List<String> search(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    return [
      for (var i = _messages.length - 1; i >= 0; i--)
        if (!_isStreaming(_messages[i]) &&
            _lowercaseText(_messages[i]).contains(needle))
          _messages[i].id,
    ];
  }

  static bool _isStreaming(ChatMessage message) =>
      message is TextMessage && message.isStreaming;

  // Parsing markdown is the expensive part of a search: do it once per
  // version of each message.
  String _lowercaseText(ChatMessage message) {
    final cached = _searchText[message.id];
    if (cached != null && identical(cached.$1, message)) return cached.$2;
    final text = searchableText(message).toLowerCase();
    _searchText[message.id] = (message, text);
    return text;
  }

  /// Plain text of [message] used by [search].
  static String searchableText(ChatMessage message) =>
      message.deletedAt != null ? '' : _searchable(message);

  static String _searchable(ChatMessage message) => switch (message) {
        TextMessage(:final text) => MarkdownParser.toPlainText(text),
        SystemMessage(:final text) => text,
        ImageMessage(:final caption) =>
          caption == null ? '' : MarkdownParser.toPlainText(caption),
        FileMessage(:final name) => name,
        PollMessage(:final question, :final options) =>
          [question, ...options.map((o) => o.text)].join(' '),
        CountdownMessage(:final title, :final description) =>
          '$title ${description ?? ''}',
        SurveyMessage(:final title, :final description, :final questions) => [
            title,
            description ?? '',
            ...questions.map((q) => q.title)
          ].join(' '),
        LocationMessage(:final title, :final address) =>
          '${title ?? ''} ${address ?? ''}',
        EventMessage(:final title, :final location, :final description) =>
          '$title ${location ?? ''} ${description ?? ''}',
        ContactMessage(:final name, :final organization) =>
          '$name ${organization ?? ''}',
        StickerMessage(:final label) => label ?? '',
        VoiceMessage(:final transcript) => transcript ?? '',
        VideoMessage(:final caption) =>
          caption == null ? '' : MarkdownParser.toPlainText(caption),
        ChecklistMessage(:final title, :final items) =>
          [title, ...items.map((i) => i.text)].join(' '),
        ProductMessage(:final text, :final products) => [
            if (text != null) MarkdownParser.toPlainText(text),
            ...products.map((p) => '${p.title} ${p.subtitle ?? ''}'),
          ].join(' '),
        PaymentMessage(:final amount, :final note) => '$amount ${note ?? ''}',
        CallMessage() || CustomMessage() => '',
      };

  /// Removes the message with [id]. Returns `false` if it did not exist.
  bool remove(String id) {
    if (_disposed) return false;
    id = resolveId(id);
    final index = _indexOf(id);
    if (index == -1) return false;
    _messages.removeAt(index);
    _byId.remove(id);
    _searchText.remove(id);
    _structureRevision++;
    _watchers.remove(id)?.dispose();
    _expiryTimers.remove(id)?.cancel();
    composer._sync(messageById);
    _forget({id});
    notifyListeners();
    return true;
  }

  /// Replaces every message, for example after a full resync or when
  /// switching conversations.
  ///
  /// A reply or edit in progress is cancelled when its message is gone.
  /// Pass [newConversation] when the messages belong to another
  /// conversation: the reply, edit, typing users, attachments and draft of
  /// the previous one are cleared too.
  ///
  /// Throws an [ArgumentError] if two messages share an ID.
  void setMessages(
    Iterable<ChatMessage> messages, {
    bool newConversation = false,
  }) {
    if (_disposed) return;
    final previous = List<ChatMessage>.of(_messages);
    _messages.clear();
    _byId.clear();
    _structureRevision++;
    try {
      _addAllSorted(messages);
    } on ArgumentError {
      _messages
        ..clear()
        ..addAll(previous);
      _byId
        ..clear()
        ..addEntries(previous.map((m) => MapEntry(m.id, m)));
      rethrow;
    }
    final ids = _byId.keys.toSet();
    _searchText.removeWhere((id, _) => !ids.contains(id));
    for (final timer in _expiryTimers.values) {
      timer.cancel();
    }
    _expiryTimers.clear();
    _messages.forEach(_scheduleExpiry);
    _watchers.removeWhere((id, watcher) {
      if (ids.contains(id)) return false;
      watcher.dispose();
      return true;
    });
    for (final message in _messages) {
      _watchers[message.id]?.value = message;
    }
    _forget({
      ..._pinnedIds.value,
      ..._selectedIds.value,
      ..._savedIds.value,
    }.where((id) => !ids.contains(id)).toSet());
    // A reply or edit can only target a message of this conversation.
    if (newConversation) {
      _conversationRevision++;
      composer.reset();
      _typingUsers.value = const [];
      for (final timer in _typingTimers.values) {
        timer.cancel();
      }
      _typingTimers.clear();
      _aliases.clear();
      _previousIds.clear();
    } else {
      composer._sync(messageById);
    }
    notifyListeners();
  }

  /// Removes every message.
  void clear() => setMessages(const []);

  /// Shows or hides the typing indicator for [user].
  ///
  /// With a [typingTimeout], the user is hidden again after it unless you
  /// call this again with `isTyping: true`.
  void setTyping(ChatUser user, {required bool isTyping}) {
    if (_disposed) return;
    _typingTimers.remove(user.id)?.cancel();
    final timeout = typingTimeout;
    if (isTyping && timeout != null) {
      _typingTimers[user.id] = Timer(timeout, () {
        _typingTimers.remove(user.id);
        setTyping(user, isTyping: false);
      });
    }
    final current = _typingUsers.value;
    final index = current.indexWhere((u) => u.id == user.id);
    if (isTyping && index == -1) {
      _typingUsers.value = List.unmodifiable([...current, user]);
    } else if (!isTyping && index != -1) {
      _typingUsers.value = List.unmodifiable([...current]..removeAt(index));
    }
  }

  /// Returns a listenable that always holds the latest version of the
  /// message with [id].
  ///
  /// Use it to build widgets that react to content changes of one message.
  /// Throws an [ArgumentError] if the message does not exist.
  ValueListenable<ChatMessage> watch(String id) {
    id = resolveId(id);
    final existing = _watchers[id];
    if (existing != null) return existing;
    final message = messageById(id);
    if (message == null) {
      throw ArgumentError.value(id, 'id', 'No message with this ID');
    }
    // After dispose nothing updates or frees the watchers: hand out a fixed
    // value that is not kept, so it does not leak.
    if (_disposed) return ValueNotifier<ChatMessage>(message);
    return _watchers[id] = ValueNotifier<ChatMessage>(message);
  }

  @override
  void dispose() {
    _disposed = true;
    for (final watcher in _watchers.values) {
      watcher.dispose();
    }
    _watchers.clear();
    _typingUsers.dispose();
    _pinnedIds.dispose();
    _selectedIds.dispose();
    _savedIds.dispose();
    _scrollRequests.close();
    _contentChanges.dispose();
    composer.dispose();
    for (final timer in _expiryTimers.values) {
      timer.cancel();
    }
    _expiryTimers.clear();
    for (final timer in _typingTimers.values) {
      timer.cancel();
    }
    _typingTimers.clear();
    super.dispose();
  }

  // Removes the message when its expiresAt passes.
  void _scheduleExpiry(ChatMessage message) {
    _expiryTimers.remove(message.id)?.cancel();
    final expiresAt = message.expiresAt;
    if (!removeExpiredMessages || expiresAt == null) return;
    final delay = expiresAt.difference(DateTime.now());
    _expiryTimers[message.id] = Timer(
      delay.isNegative ? Duration.zero : delay,
      () {
        _expiryTimers.remove(message.id);
        remove(message.id);
      },
    );
  }

  // Drops pins and selection of messages that no longer exist.
  void _forget(Set<String> ids) {
    if (ids.isEmpty) return;
    if (_pinnedIds.value.any(ids.contains)) {
      _pinnedIds.value = List.unmodifiable(
        _pinnedIds.value.where((id) => !ids.contains(id)),
      );
    }
    if (_savedIds.value.any(ids.contains)) {
      _savedIds.value = Set.unmodifiable(
        _savedIds.value.where((id) => !ids.contains(id)),
      );
    }
    if (_selectedIds.value.any(ids.contains)) {
      _selectedIds.value = Set.unmodifiable(
        _selectedIds.value.where((id) => !ids.contains(id)),
      );
    }
  }

  // Binary search by time, then a walk over the messages sent at the same
  // moment: O(log n) instead of a scan of the conversation.
  int _indexOf(String id) {
    final message = _byId[id];
    if (message == null) return -1;
    final time = message.createdAt;
    for (var i = _lowerBound(time); i < _messages.length; i++) {
      if (identical(_messages[i], message)) return i;
      if (_messages[i].createdAt.isAfter(time)) break;
    }
    assert(false, 'chatx: message $id is not where its time says');
    return _messages.indexWhere((m) => m.id == id);
  }

  // Index of the first message not sent before [time].
  int _lowerBound(DateTime time) {
    var low = 0;
    var high = _messages.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (_messages[mid].createdAt.isBefore(time)) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  void _ensureNew(String id) {
    if (_byId.containsKey(id)) {
      throw ArgumentError.value(
        id,
        'message.id',
        'A message with this ID already exists. Use upsert() instead',
      );
    }
  }

  void _addAllSorted(Iterable<ChatMessage> messages) {
    final list = messages.toList(growable: false);
    final ids = <String>{};
    for (final message in list) {
      if (!ids.add(message.id)) {
        throw ArgumentError.value(message.id, 'messages', 'Duplicate ID');
      }
      _ensureNew(message.id);
    }
    _mergeSorted(list);
  }

  // Sorts the batch, then merges it with the conversation in one pass:
  // O(n + m log m) instead of one list insert per message. Both sorts are
  // stable, and on equal times the messages already present come first.
  void _mergeSorted(List<ChatMessage> messages) {
    final batch = [...messages];
    if (batch.isEmpty) return;
    mergeSort<ChatMessage>(
      batch,
      compare: (a, b) => a.createdAt.compareTo(b.createdAt),
    );
    for (final message in batch) {
      _byId[message.id] = message;
    }
    if (_messages.isEmpty ||
        !_messages.last.createdAt.isAfter(batch.first.createdAt)) {
      _messages.addAll(batch);
      return;
    }
    _structureRevision++;
    final merged = <ChatMessage>[];
    var i = 0;
    var j = 0;
    while (i < _messages.length && j < batch.length) {
      if (batch[j].createdAt.isBefore(_messages[i].createdAt)) {
        merged.add(batch[j++]);
      } else {
        merged.add(_messages[i++]);
      }
    }
    merged
      ..addAll(_messages.skip(i))
      ..addAll(batch.skip(j));
    _messages
      ..clear()
      ..addAll(merged);
  }

  // Binary search for the upper bound keeps equal timestamps in insertion
  // order. The fast path covers the common "new message at the end" case.
  void _insertSorted(ChatMessage message) {
    _byId[message.id] = message;
    final time = message.createdAt;
    if (_messages.isEmpty || !_messages.last.createdAt.isAfter(time)) {
      _messages.add(message);
      return;
    }
    _structureRevision++;
    var low = 0;
    var high = _messages.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (_messages[mid].createdAt.isAfter(time)) {
        high = mid;
      } else {
        low = mid + 1;
      }
    }
    _messages.insert(low, message);
  }
}

/// A request to scroll to a message, sent by
/// [ChatController.scrollToMessage].
@immutable
class ChatScrollRequest {
  /// Creates a scroll request.
  const ChatScrollRequest(this.messageId, {this.highlight = true});

  /// The message to reveal.
  final String messageId;

  /// Whether to flash the message after scrolling.
  final bool highlight;
}

class _Signal extends ChangeNotifier {
  String? id;

  void notify(String? id) {
    this.id = id;
    notifyListeners();
  }
}
