import 'package:flutter/widgets.dart';

import '../chat_scope.dart';

/// Formats the "is typing" label for the given display names.
typedef ChatTypingLabel = String Function(List<String> names);

/// Formats a label that depends on a count.
typedef ChatCountLabel = String Function(int count);

/// Formats a label that includes a user's display name.
typedef ChatNameLabel = String Function(String name);

/// Formats a step label such as "Question 2 of 5".
typedef ChatStepLabel = String Function(int current, int total);

/// Formats the RSVP counters of an event.
typedef ChatRsvpLabel = String Function(int going, int maybe);

/// Formats the accessibility label of a reaction chip.
typedef ChatReactionLabel = String Function(
  String emoji,
  int count, {
  required bool includesYou,
});

/// User-facing strings of chatx.
///
/// English ([en]), Spanish ([es]), Portuguese ([pt]), French ([fr]) and
/// German ([de]) ship with the package. chatx picks one
/// from the ambient [Locale] and falls back to English. Dates and times use
/// your app's `MaterialLocalizations`, so they follow every locale your app
/// supports.
///
/// Override some strings:
///
/// ```dart
/// ChatView(
///   localizations: ChatLocalizations.en.copyWith(inputHint: 'Say hi'),
///   // ...
/// )
/// ```
///
/// Add a language by passing your strings through `ChatView.localizations`.
/// Every string you leave out is English, so a new chatx version that adds
/// strings never breaks your translation:
///
/// ```dart
/// const italian = ChatLocalizations(
///   inputHint: 'Messaggio',
///   sendButton: 'Invia',
///   today: 'Oggi',
///   // ...
/// );
/// ```
@immutable
class ChatLocalizations {
  /// Creates a set of strings. Every string you leave out is English.
  const ChatLocalizations({
    this.inputHint = 'Message',
    this.sendButton = 'Send',
    this.today = 'Today',
    this.yesterday = 'Yesterday',
    this.edited = 'edited',
    this.you = 'You',
    this.someone = 'Someone',
    this.typing = _typingEn,
    this.copy = 'Copy text',
    this.retry = 'Retry',
    this.failedToSend = 'Not sent. Tap to retry.',
    this.loadMoreFailed = 'Could not load older messages.',
    this.scrollToBottom = 'Scroll to latest messages',
    this.unreadMessages = _unreadEn,
    this.emptyState = 'No messages yet. Say hello!',
    this.unsupportedMessage = 'This message type is not supported.',
    this.statusSending = 'Sending',
    this.statusSent = 'Sent',
    this.statusDelivered = 'Delivered',
    this.statusRead = 'Read',
    this.statusFailed = 'Failed to send',
    this.reply = 'Reply',
    this.edit = 'Edit',
    this.delete = 'Delete',
    this.cancel = 'Cancel',
    this.replyingTo = _replyingToEn,
    this.editingMessage = 'Editing message',
    this.unreadSeparator = 'New messages',
    this.quoteUnavailable = 'Original message not available',
    this.addReaction = 'Add reaction',
    this.reactionLabel = _reactionEn,
    this.reactions = 'Reactions',
    this.spoiler = 'Spoiler. Double tap to reveal.',
    this.photo = 'Photo',
    this.file = 'File',
    this.voiceMessage = 'Voice message',
    this.poll = 'Poll',
    this.pollVotes = _votesEn,
    this.pollSelectOne = 'Select one',
    this.pollSelectMany = 'Select one or more',
    this.pollClosed = 'Final results',
    this.countdownCompleted = "It's time!",
    this.countdownDays = 'days',
    this.countdownHours = 'hours',
    this.countdownMinutes = 'min',
    this.countdownSeconds = 'sec',
    this.pinnedMessage = 'Pinned message',
    this.pin = 'Pin',
    this.unpin = 'Unpin',
    this.select = 'Select',
    this.selectedCount = _selectedEn,
    this.searchHint = 'Search',
    this.searchNoResults = 'No results',
    this.searchPrevious = 'Previous result',
    this.searchNext = 'Next result',
    this.holdToRecord = 'Hold to record a voice message',
    this.slideToCancel = 'Slide to cancel',
    this.play = 'Play',
    this.pause = 'Pause',
    this.uploading = 'Uploading',
    this.close = 'Close',
    this.mentionSuggestions = 'Mention suggestions',
    this.survey = 'Survey',
    this.surveyQuestions = _questionsEn,
    this.surveyResponses = _responsesEn,
    this.surveyAnswer = 'Answer',
    this.surveyAnswered = 'Answered',
    this.surveyClosed = 'Closed',
    this.surveyStep = _stepEn,
    this.surveyNext = 'Next',
    this.surveyBack = 'Back',
    this.surveySubmit = 'Submit',
    this.surveyOptional = 'Optional',
    this.surveyTextHint = 'Your answer',
    this.npsLow = 'Not likely',
    this.npsHigh = 'Very likely',
    this.threadReplies = _repliesEn,
    this.seenBy = _seenByEn,
    this.messageInfo = 'Info',
    this.readBy = 'Read by',
    this.forward = 'Forward',
    this.forwardedFrom = _forwardedEn,
    this.expiresIn = _expiresEn,
    this.online = 'online',
    this.lastSeen = _lastSeenEn,
    this.justNow = 'just now',
    this.minutesAgo = _minutesAgoEn,
    this.todayAt = _todayAtEn,
    this.yesterdayAt = _yesterdayAtEn,
    this.members = _membersEn,
    this.emoji = 'Emoji',
    this.keyboard = 'Keyboard',
    this.searchEmoji = 'Search emoji',
    this.emojiCategories = _emojiCategoriesEn,
    this.moreReactions = 'More reactions',
    this.typingShort = 'typing…',
    this.regenerate = 'Regenerate',
    this.goodResponse = 'Good response',
    this.badResponse = 'Bad response',
    this.stopGenerating = 'Stop generating',
    this.copyCode = 'Copy code',
    this.copied = 'Copied',
    this.translate = 'Translate',
    this.translated = 'Translated',
    this.showOriginal = 'Show original',
    this.showTranslation = 'Show translation',
    this.translating = 'Translating…',
    this.translationFailed = "Couldn't translate",
    this.location = 'Location',
    this.liveLocation = 'Live location',
    this.liveUntil = _liveUntilEn,
    this.event = 'Event',
    this.rsvpGoing = 'Going',
    this.rsvpMaybe = 'Maybe',
    this.rsvpNotGoing = "Can't go",
    this.rsvpSummary = _rsvpEn,
    this.contact = 'Contact',
    this.call = 'Call',
    this.sendEmail = 'Email',
    this.addContact = 'Add contact',
    this.sticker = 'Sticker',
    this.deleteForEveryone = 'Delete for everyone',
    this.messageDeleted = 'This message was deleted',
    this.editHistory = 'Edit history',
    this.currentVersion = 'Current',
    this.scheduledFor = _scheduledEn,
    this.scheduleMessage = 'Schedule message',
    this.sendNow = 'Send now',
    this.inOneHour = 'In 1 hour',
    this.tonight = 'Tonight',
    this.tomorrowMorning = 'Tomorrow morning',
    this.pickDateTime = 'Pick date and time',
    this.readOnly = 'Only admins can send messages',
    this.slowModeWait = _slowEn,
    this.report = 'Report',
    this.block = _blockEn,
    this.save = 'Save',
    this.unsave = 'Remove from saved',
    this.saved = 'Saved',
    this.statusQueued = 'Waiting for network',
    this.offline = 'Waiting for network…',
    this.connecting = 'Connecting…',
    this.attach = 'Attach',
    this.removeAttachment = 'Remove',
    this.addCaption = 'Add a caption…',
    this.bold = 'Bold',
    this.italic = 'Italic',
    this.strikethrough = 'Strikethrough',
    this.code = 'Code',
    this.link = 'Link',
    this.thinking = 'Thinking…',
    this.reasoning = 'Reasoning',
    this.sources = 'Sources',
    this.previousVersion = 'Previous version',
    this.nextVersion = 'Next version',
    this.video = 'Video',
    this.playVideo = 'Play video',
    this.transcribe = 'Transcribe',
    this.transcribing = 'Transcribing…',
    this.checklist = 'Checklist',
    this.view = 'View',
    this.paymentRequest = 'Payment request',
    this.paymentSent = 'Payment sent',
    this.pay = 'Pay',
    this.decline = 'Decline',
    this.paymentPending = 'Pending',
    this.paymentPaid = 'Paid',
    this.paymentDeclined = 'Declined',
    this.paymentCancelled = 'Cancelled',
    this.voiceCall = 'Voice call',
    this.videoCall = 'Video call',
    this.missedCall = 'Missed',
    this.declinedCall = 'Declined',
    this.callBack = 'Call back',
    this.roleOwner = 'Owner',
    this.roleAdmin = 'Admin',
    this.roleModerator = 'Mod',
    this.sendMessage = 'Message',
    this.membersTitle = 'Members',
    this.media = 'Media',
    this.files = 'Files',
    this.links = 'Links',
    this.galleryEmpty = 'Nothing here yet',
    this.jumpToDate = 'Jump to date',
    this.moreActions = 'More actions',
    this.thoughtFor = _thoughtForEn,
    this.checklistProgress = _checklistProgressEn,
    this.unreadMentions = _unreadMentionsEn,
    this.answerComplete = _answerCompleteEn,
    this.spoilerTag = 'Spoiler',
  });

  /// Placeholder of the message input.
  final String inputHint;

  /// Accessibility label of the send button.
  final String sendButton;

  /// Day separator label for today.
  final String today;

  /// Day separator label for yesterday.
  final String yesterday;

  /// Label shown next to the time of edited messages.
  final String edited;

  /// Name used for the current user in accessibility labels.
  final String you;

  /// Name used for users without a display name.
  final String someone;

  /// Label of the typing indicator.
  final ChatTypingLabel typing;

  /// Label of the "copy text" action.
  final String copy;

  /// Label of retry buttons.
  final String retry;

  /// Shown under a message that failed to send.
  final String failedToSend;

  /// Shown when loading older messages failed.
  final String loadMoreFailed;

  /// Accessibility label of the scroll-to-bottom button.
  final String scrollToBottom;

  /// Accessibility label of the unread counter.
  final ChatCountLabel unreadMessages;

  /// Shown when the conversation has no messages.
  final String emptyState;

  /// Shown for a `CustomMessage` without a `customMessageBuilder`.
  final String unsupportedMessage;

  /// Accessibility label for `MessageStatus.sending`.
  final String statusSending;

  /// Accessibility label for `MessageStatus.sent`.
  final String statusSent;

  /// Accessibility label for `MessageStatus.delivered`.
  final String statusDelivered;

  /// Accessibility label for `MessageStatus.read`.
  final String statusRead;

  /// Accessibility label for `MessageStatus.failed`.
  final String statusFailed;

  /// Label of the "reply" action.
  final String reply;

  /// Label of the "edit" action.
  final String edit;

  /// Label of the "delete" action.
  final String delete;

  /// Accessibility label of buttons that cancel a reply or an edit.
  final String cancel;

  /// Title of the reply banner above the input.
  final ChatNameLabel replyingTo;

  /// Title of the edit banner above the input.
  final String editingMessage;

  /// Label of the separator above the first unread message.
  final String unreadSeparator;

  /// Shown in a reply quote when the original message is not loaded or was deleted.
  final String quoteUnavailable;

  /// Accessibility label of the quick reaction row.
  final String addReaction;

  /// Accessibility label of a reaction chip.
  final ChatReactionLabel reactionLabel;

  /// Title of the sheet that lists the reactions of a message.
  final String reactions;

  /// Accessibility label of hidden spoiler text.
  final String spoiler;

  /// Preview label of image messages.
  final String photo;

  /// Preview label of file messages.
  final String file;

  /// Preview and accessibility label of voice notes.
  final String voiceMessage;

  /// Preview label of polls.
  final String poll;

  /// Vote counter of polls.
  final ChatCountLabel pollVotes;

  /// Hint of single-answer polls.
  final String pollSelectOne;

  /// Hint of multiple-answer polls.
  final String pollSelectMany;

  /// Label of closed polls.
  final String pollClosed;

  /// Default label of countdowns that reached zero.
  final String countdownCompleted;

  /// Unit label for days in countdowns.
  final String countdownDays;

  /// Unit label for hours in countdowns.
  final String countdownHours;

  /// Unit label for minutes in countdowns.
  final String countdownMinutes;

  /// Unit label for seconds in countdowns.
  final String countdownSeconds;

  /// Title of the pinned message banner.
  final String pinnedMessage;

  /// Label of the "pin" action.
  final String pin;

  /// Label of the "unpin" action.
  final String unpin;

  /// Label of the "select" action.
  final String select;

  /// Title of the selection bar.
  final ChatCountLabel selectedCount;

  /// Placeholder of the search field.
  final String searchHint;

  /// Shown when a search has no results.
  final String searchNoResults;

  /// Accessibility label of the "older result" button.
  final String searchPrevious;

  /// Accessibility label of the "newer result" button.
  final String searchNext;

  /// Accessibility label of the record button.
  final String holdToRecord;

  /// Hint shown while recording.
  final String slideToCancel;

  /// Accessibility label of the play button.
  final String play;

  /// Accessibility label of the pause button.
  final String pause;

  /// Accessibility label of upload progress.
  final String uploading;

  /// Accessibility label of close buttons.
  final String close;

  /// Accessibility label of the mention suggestions list.
  final String mentionSuggestions;

  /// Label of survey messages.
  final String survey;

  /// Question counter of surveys.
  final ChatCountLabel surveyQuestions;

  /// Response counter of surveys.
  final ChatCountLabel surveyResponses;

  /// Button that opens a survey.
  final String surveyAnswer;

  /// Shown on surveys the user already answered.
  final String surveyAnswered;

  /// Shown on closed surveys.
  final String surveyClosed;

  /// Progress label inside a survey.
  final ChatStepLabel surveyStep;

  /// Button to go to the next question.
  final String surveyNext;

  /// Button to go to the previous question.
  final String surveyBack;

  /// Button that sends the survey.
  final String surveySubmit;

  /// Marks optional questions.
  final String surveyOptional;

  /// Placeholder of text answers.
  final String surveyTextHint;

  /// Label under 0 in NPS questions.
  final String npsLow;

  /// Label under 10 in NPS questions.
  final String npsHigh;

  /// Reply counter under messages with a thread.
  final ChatCountLabel threadReplies;

  /// "Seen by" label in group chats.
  final ChatTypingLabel seenBy;

  /// Label of the "info" action and title of the info sheet.
  final String messageInfo;

  /// Section title of the info sheet.
  final String readBy;

  /// Label of the "forward" action.
  final String forward;

  /// Label of forwarded messages.
  final ChatNameLabel forwardedFrom;

  /// Accessibility label of disappearing messages.
  final ChatNameLabel expiresIn;

  /// Presence label in `ChatHeader`.
  final String online;

  /// "Last seen" label in `ChatHeader`.
  final ChatNameLabel lastSeen;

  /// Relative time for less than a minute ago.
  final String justNow;

  /// Relative time in minutes.
  final ChatCountLabel minutesAgo;

  /// Relative time earlier today.
  final ChatNameLabel todayAt;

  /// Relative time yesterday.
  final ChatNameLabel yesterdayAt;

  /// Member counter in `ChatHeader`.
  final ChatCountLabel members;

  /// Accessibility label of the emoji button.
  final String emoji;

  /// Accessibility label of the button that returns to the keyboard.
  final String keyboard;

  /// Placeholder of the emoji search field.
  final String searchEmoji;

  /// Names of the emoji categories: recent, smileys, people, nature, food,
  /// activities, travel, objects, symbols and flags.
  final List<String> emojiCategories;

  /// Accessibility label of the button that opens all emoji for reactions.
  final String moreReactions;

  /// Typing label of one-to-one chats in `ChatHeader`.
  final String typingShort;

  /// Action that asks the assistant for a new answer.
  final String regenerate;

  /// Thumbs-up button of AI answers.
  final String goodResponse;

  /// Thumbs-down button of AI answers.
  final String badResponse;

  /// Button that stops a streamed answer.
  final String stopGenerating;

  /// Button on code blocks.
  final String copyCode;

  /// Confirmation after copying.
  final String copied;

  /// Action that translates a message.
  final String translate;

  /// Label of translated messages.
  final String translated;

  /// Shows the original text of a translated message.
  final String showOriginal;

  /// Shows the translation again.
  final String showTranslation;

  /// Shown while a translation loads.
  final String translating;

  /// Shown when a translation fails.
  final String translationFailed;

  /// Label of location messages.
  final String location;

  /// Label of live locations.
  final String liveLocation;

  /// End time of a live location.
  final ChatNameLabel liveUntil;

  /// Label of event messages.
  final String event;

  /// RSVP: will attend.
  final String rsvpGoing;

  /// RSVP: might attend.
  final String rsvpMaybe;

  /// RSVP: will not attend.
  final String rsvpNotGoing;

  /// Counters under an event.
  final ChatRsvpLabel rsvpSummary;

  /// Label of contact cards.
  final String contact;

  /// Button that calls a contact.
  final String call;

  /// Button that emails a contact.
  final String sendEmail;

  /// Button that saves a contact.
  final String addContact;

  /// Preview label of stickers.
  final String sticker;

  /// Action that deletes a message for everyone.
  final String deleteForEveryone;

  /// Placeholder of deleted messages.
  final String messageDeleted;

  /// Title of the edit history sheet.
  final String editHistory;

  /// Marks the current version in the edit history.
  final String currentVersion;

  /// Label of scheduled messages.
  final ChatNameLabel scheduledFor;

  /// Title of the schedule sheet.
  final String scheduleMessage;

  /// Sends a scheduled message right away.
  final String sendNow;

  /// Schedule option.
  final String inOneHour;

  /// Schedule option: today at 8 PM.
  final String tonight;

  /// Schedule option: tomorrow at 9 AM.
  final String tomorrowMorning;

  /// Schedule option that opens date and time pickers.
  final String pickDateTime;

  /// Default banner when only admins can write.
  final String readOnly;

  /// Shown while slow mode blocks the input.
  final ChatNameLabel slowModeWait;

  /// Action that reports a message.
  final String report;

  /// Action that blocks the author.
  final ChatNameLabel block;

  /// Action that saves a message.
  final String save;

  /// Action that removes a message from saved.
  final String unsave;

  /// Accessibility label of the saved icon.
  final String saved;

  /// Status label of a message waiting for the network.
  final String statusQueued;

  /// Banner shown while the device is offline.
  final String offline;

  /// Banner shown while the connection is coming back.
  final String connecting;

  /// Tooltip of the attach button.
  final String attach;

  /// Tooltip of the button that removes an attachment from the tray.
  final String removeAttachment;

  /// Placeholder of the input while attachments are waiting.
  final String addCaption;

  /// Formatting action.
  final String bold;

  /// Formatting action.
  final String italic;

  /// Formatting action.
  final String strikethrough;

  /// Formatting action.
  final String code;

  /// Formatting action.
  final String link;

  /// Label while an AI model is thinking.
  final String thinking;

  /// Label of a reasoning block without a duration.
  final String reasoning;

  /// Title of the sources of an AI answer.
  final String sources;

  /// Button that shows the previous version of an AI answer.
  final String previousVersion;

  /// Button that shows the next version of an AI answer.
  final String nextVersion;

  /// Preview of a video message.
  final String video;

  /// Accessibility label of the play button of a video.
  final String playVideo;

  /// Button that asks for the transcript of a voice note.
  final String transcribe;

  /// Label while a voice note is transcribed.
  final String transcribing;

  /// Preview of a checklist message.
  final String checklist;

  /// Default label of product buttons.
  final String view;

  /// Title of a payment request.
  final String paymentRequest;

  /// Title of a sent payment.
  final String paymentSent;

  /// Button that pays a request.
  final String pay;

  /// Button that declines a payment request.
  final String decline;

  /// Status of a pending payment.
  final String paymentPending;

  /// Status of a paid request.
  final String paymentPaid;

  /// Status of a declined request.
  final String paymentDeclined;

  /// Status of a cancelled request.
  final String paymentCancelled;

  /// Title of a voice call entry.
  final String voiceCall;

  /// Title of a video call entry.
  final String videoCall;

  /// Label of a missed call.
  final String missedCall;

  /// Label of a declined call.
  final String declinedCall;

  /// Button that calls back.
  final String callBack;

  /// Badge of the group owner.
  final String roleOwner;

  /// Badge of an administrator.
  final String roleAdmin;

  /// Badge of a moderator.
  final String roleModerator;

  /// Action of the profile sheet.
  final String sendMessage;

  /// Title of the member list.
  final String membersTitle;

  /// Tab of the media gallery.
  final String media;

  /// Tab of the media gallery.
  final String files;

  /// Tab of the media gallery.
  final String links;

  /// Empty state of a gallery tab.
  final String galleryEmpty;

  /// Action that opens a date picker to jump in the history.
  final String jumpToDate;

  /// Tooltip of the button that opens the message menu.
  final String moreActions;

  /// Label of a finished reasoning block. The count is in seconds.
  final ChatCountLabel thoughtFor;

  /// Progress of a checklist.
  final ChatStepLabel checklistProgress;

  /// Accessibility label of the button that jumps to unread mentions.
  final ChatCountLabel unreadMentions;

  /// Read by screen readers when a streamed answer from another user ends.
  /// Receives the author's name.
  final ChatNameLabel answerComplete;

  /// Tag shown over hidden spoiler media.
  final String spoilerTag;

  /// English strings.
  static const ChatLocalizations en = ChatLocalizations();

  /// Spanish strings.
  static const ChatLocalizations es = ChatLocalizations(
    inputHint: 'Mensaje',
    sendButton: 'Enviar',
    today: 'Hoy',
    yesterday: 'Ayer',
    edited: 'editado',
    you: 'Tú',
    someone: 'Alguien',
    typing: _typingEs,
    copy: 'Copiar texto',
    retry: 'Reintentar',
    failedToSend: 'No enviado. Toca para reintentar.',
    loadMoreFailed: 'No se pudieron cargar mensajes anteriores.',
    scrollToBottom: 'Ir a los mensajes más recientes',
    unreadMessages: _unreadEs,
    emptyState: 'Aún no hay mensajes. ¡Saluda!',
    unsupportedMessage: 'Este tipo de mensaje no es compatible.',
    statusSending: 'Enviando',
    statusSent: 'Enviado',
    statusDelivered: 'Entregado',
    statusRead: 'Leído',
    statusFailed: 'Error al enviar',
    reply: 'Responder',
    edit: 'Editar',
    delete: 'Eliminar',
    cancel: 'Cancelar',
    replyingTo: _replyingToEs,
    editingMessage: 'Editando mensaje',
    unreadSeparator: 'Mensajes nuevos',
    quoteUnavailable: 'Mensaje original no disponible',
    addReaction: 'Agregar reacción',
    reactionLabel: _reactionEs,
    reactions: 'Reacciones',
    spoiler: 'Spoiler. Toca dos veces para mostrar.',
    photo: 'Foto',
    file: 'Archivo',
    voiceMessage: 'Mensaje de voz',
    poll: 'Votación',
    pollVotes: _votesEs,
    pollSelectOne: 'Elige una',
    pollSelectMany: 'Elige una o más',
    pollClosed: 'Resultados finales',
    countdownCompleted: '¡Llegó el momento!',
    countdownDays: 'días',
    countdownHours: 'horas',
    countdownMinutes: 'min',
    countdownSeconds: 'seg',
    pinnedMessage: 'Mensaje fijado',
    pin: 'Fijar',
    unpin: 'Desfijar',
    select: 'Seleccionar',
    selectedCount: _selectedEs,
    searchHint: 'Buscar',
    searchNoResults: 'Sin resultados',
    searchPrevious: 'Resultado anterior',
    searchNext: 'Resultado siguiente',
    holdToRecord: 'Mantén presionado para grabar',
    slideToCancel: 'Desliza para cancelar',
    play: 'Reproducir',
    pause: 'Pausar',
    uploading: 'Subiendo',
    close: 'Cerrar',
    mentionSuggestions: 'Sugerencias de menciones',
    survey: 'Encuesta',
    surveyQuestions: _questionsEs,
    surveyResponses: _responsesEs,
    surveyAnswer: 'Responder',
    surveyAnswered: 'Respondida',
    surveyClosed: 'Cerrada',
    surveyStep: _stepEs,
    surveyNext: 'Siguiente',
    surveyBack: 'Atrás',
    surveySubmit: 'Enviar',
    surveyOptional: 'Opcional',
    surveyTextHint: 'Tu respuesta',
    npsLow: 'Poco probable',
    npsHigh: 'Muy probable',
    threadReplies: _repliesEs,
    seenBy: _seenByEs,
    messageInfo: 'Info',
    readBy: 'Leído por',
    forward: 'Reenviar',
    forwardedFrom: _forwardedEs,
    expiresIn: _expiresEs,
    online: 'en línea',
    lastSeen: _lastSeenEs,
    justNow: 'hace un momento',
    minutesAgo: _minutesAgoEs,
    todayAt: _todayAtEs,
    yesterdayAt: _yesterdayAtEs,
    members: _membersEs,
    emoji: 'Emoji',
    keyboard: 'Teclado',
    searchEmoji: 'Buscar emoji',
    emojiCategories: _emojiCategoriesEs,
    moreReactions: 'Más reacciones',
    typingShort: 'escribiendo…',
    regenerate: 'Regenerar',
    goodResponse: 'Buena respuesta',
    badResponse: 'Mala respuesta',
    stopGenerating: 'Detener',
    copyCode: 'Copiar código',
    copied: 'Copiado',
    translate: 'Traducir',
    translated: 'Traducido',
    showOriginal: 'Ver original',
    showTranslation: 'Ver traducción',
    translating: 'Traduciendo…',
    translationFailed: 'No se pudo traducir',
    location: 'Ubicación',
    liveLocation: 'Ubicación en vivo',
    liveUntil: _liveUntilEs,
    event: 'Evento',
    rsvpGoing: 'Asistiré',
    rsvpMaybe: 'Tal vez',
    rsvpNotGoing: 'No puedo',
    rsvpSummary: _rsvpEs,
    contact: 'Contacto',
    call: 'Llamar',
    sendEmail: 'Correo',
    addContact: 'Agregar',
    sticker: 'Sticker',
    deleteForEveryone: 'Eliminar para todos',
    messageDeleted: 'Este mensaje fue eliminado',
    editHistory: 'Historial de ediciones',
    currentVersion: 'Actual',
    scheduledFor: _scheduledEs,
    scheduleMessage: 'Programar mensaje',
    sendNow: 'Enviar ahora',
    inOneHour: 'En 1 hora',
    tonight: 'Esta noche',
    tomorrowMorning: 'Mañana por la mañana',
    pickDateTime: 'Elegir fecha y hora',
    readOnly: 'Solo los administradores pueden enviar mensajes',
    slowModeWait: _slowEs,
    report: 'Reportar',
    block: _blockEs,
    save: 'Guardar',
    unsave: 'Quitar de guardados',
    saved: 'Guardado',
    statusQueued: 'Esperando conexión',
    offline: 'Esperando conexión…',
    connecting: 'Conectando…',
    attach: 'Adjuntar',
    removeAttachment: 'Quitar',
    addCaption: 'Añade un comentario…',
    bold: 'Negrita',
    italic: 'Cursiva',
    strikethrough: 'Tachado',
    code: 'Código',
    link: 'Enlace',
    thinking: 'Pensando…',
    reasoning: 'Razonamiento',
    sources: 'Fuentes',
    previousVersion: 'Versión anterior',
    nextVersion: 'Versión siguiente',
    video: 'Video',
    playVideo: 'Reproducir video',
    transcribe: 'Transcribir',
    transcribing: 'Transcribiendo…',
    checklist: 'Lista de tareas',
    view: 'Ver',
    paymentRequest: 'Solicitud de pago',
    paymentSent: 'Pago enviado',
    pay: 'Pagar',
    decline: 'Rechazar',
    paymentPending: 'Pendiente',
    paymentPaid: 'Pagado',
    paymentDeclined: 'Rechazado',
    paymentCancelled: 'Cancelado',
    voiceCall: 'Llamada de voz',
    videoCall: 'Videollamada',
    missedCall: 'Perdida',
    declinedCall: 'Rechazada',
    callBack: 'Devolver llamada',
    roleOwner: 'Propietario',
    roleAdmin: 'Admin',
    roleModerator: 'Mod',
    sendMessage: 'Mensaje',
    membersTitle: 'Miembros',
    media: 'Multimedia',
    files: 'Archivos',
    links: 'Enlaces',
    galleryEmpty: 'Aún no hay nada',
    jumpToDate: 'Ir a una fecha',
    moreActions: 'Más acciones',
    thoughtFor: _thoughtForEs,
    checklistProgress: _checklistProgressEs,
    unreadMentions: _unreadMentionsEs,
    answerComplete: _answerCompleteEs,
    spoilerTag: 'Spoiler',
  );

  /// Portuguese strings.
  static const ChatLocalizations pt = ChatLocalizations(
    inputHint: 'Mensagem',
    sendButton: 'Enviar',
    today: 'Hoje',
    yesterday: 'Ontem',
    edited: 'editada',
    you: 'Você',
    someone: 'Alguém',
    typing: _typingPt,
    copy: 'Copiar texto',
    retry: 'Tentar novamente',
    failedToSend: 'Não enviada. Toque para tentar novamente.',
    loadMoreFailed: 'Não foi possível carregar mensagens antigas.',
    scrollToBottom: 'Ir para as mensagens mais recentes',
    unreadMessages: _unreadMessagesPt,
    emptyState: 'Ainda não há mensagens. Diga olá!',
    unsupportedMessage: 'Este tipo de mensagem não é compatível.',
    statusSending: 'Enviando',
    statusSent: 'Enviada',
    statusDelivered: 'Entregue',
    statusRead: 'Lida',
    statusFailed: 'Falha no envio',
    reply: 'Responder',
    edit: 'Editar',
    delete: 'Excluir',
    cancel: 'Cancelar',
    replyingTo: _replyingToPt,
    editingMessage: 'Editando mensagem',
    unreadSeparator: 'Novas mensagens',
    quoteUnavailable: 'Mensagem original indisponível',
    addReaction: 'Adicionar reação',
    reactionLabel: _reactionLabelPt,
    reactions: 'Reações',
    spoiler: 'Spoiler. Toque duas vezes para revelar.',
    photo: 'Foto',
    file: 'Arquivo',
    voiceMessage: 'Mensagem de voz',
    poll: 'Votação',
    pollVotes: _pollVotesPt,
    pollSelectOne: 'Escolha uma',
    pollSelectMany: 'Escolha uma ou mais',
    pollClosed: 'Resultados finais',
    countdownCompleted: 'Chegou a hora!',
    countdownDays: 'dias',
    countdownHours: 'horas',
    countdownMinutes: 'min',
    countdownSeconds: 'seg',
    pinnedMessage: 'Mensagem fixada',
    pin: 'Fixar',
    unpin: 'Desafixar',
    select: 'Selecionar',
    selectedCount: _selectedCountPt,
    searchHint: 'Pesquisar',
    searchNoResults: 'Nenhum resultado',
    searchPrevious: 'Resultado anterior',
    searchNext: 'Próximo resultado',
    holdToRecord: 'Mantenha pressionado para gravar',
    slideToCancel: 'Deslize para cancelar',
    play: 'Reproduzir',
    pause: 'Pausar',
    uploading: 'Enviando',
    close: 'Fechar',
    mentionSuggestions: 'Sugestões de menção',
    survey: 'Pesquisa',
    surveyQuestions: _surveyQuestionsPt,
    surveyResponses: _surveyResponsesPt,
    surveyAnswer: 'Responder',
    surveyAnswered: 'Respondida',
    surveyClosed: 'Encerrada',
    surveyStep: _surveyStepPt,
    surveyNext: 'Próxima',
    surveyBack: 'Voltar',
    surveySubmit: 'Enviar',
    surveyOptional: 'Opcional',
    surveyTextHint: 'Sua resposta',
    npsLow: 'Pouco provável',
    npsHigh: 'Muito provável',
    threadReplies: _threadRepliesPt,
    seenBy: _seenByPt,
    messageInfo: 'Informações',
    readBy: 'Lida por',
    forward: 'Encaminhar',
    forwardedFrom: _forwardedFromPt,
    expiresIn: _expiresInPt,
    online: 'online',
    lastSeen: _lastSeenPt,
    justNow: 'agora mesmo',
    minutesAgo: _minutesAgoPt,
    todayAt: _todayAtPt,
    yesterdayAt: _yesterdayAtPt,
    members: _membersPt,
    emoji: 'Emoji',
    keyboard: 'Teclado',
    searchEmoji: 'Pesquisar emoji',
    emojiCategories: _emojiCategoriesPt,
    moreReactions: 'Mais reações',
    typingShort: 'digitando…',
    regenerate: 'Gerar novamente',
    goodResponse: 'Boa resposta',
    badResponse: 'Resposta ruim',
    stopGenerating: 'Parar',
    copyCode: 'Copiar código',
    copied: 'Copiado',
    translate: 'Traduzir',
    translated: 'Traduzida',
    showOriginal: 'Ver original',
    showTranslation: 'Ver tradução',
    translating: 'Traduzindo…',
    translationFailed: 'Não foi possível traduzir',
    location: 'Localização',
    liveLocation: 'Localização em tempo real',
    liveUntil: _liveUntilPt,
    event: 'Evento',
    rsvpGoing: 'Vou',
    rsvpMaybe: 'Talvez',
    rsvpNotGoing: 'Não vou',
    rsvpSummary: _rsvpSummaryPt,
    contact: 'Contato',
    call: 'Ligar',
    sendEmail: 'E-mail',
    addContact: 'Adicionar',
    sticker: 'Figurinha',
    deleteForEveryone: 'Excluir para todos',
    messageDeleted: 'Esta mensagem foi excluída',
    editHistory: 'Histórico de edições',
    currentVersion: 'Atual',
    scheduledFor: _scheduledForPt,
    scheduleMessage: 'Agendar mensagem',
    sendNow: 'Enviar agora',
    inOneHour: 'Em 1 hora',
    tonight: 'Hoje à noite',
    tomorrowMorning: 'Amanhã de manhã',
    pickDateTime: 'Escolher data e hora',
    readOnly: 'Somente administradores podem enviar mensagens',
    slowModeWait: _slowModeWaitPt,
    report: 'Denunciar',
    block: _blockPt,
    save: 'Salvar',
    unsave: 'Remover dos salvos',
    saved: 'Salva',
    statusQueued: 'Aguardando conexão',
    offline: 'Aguardando conexão…',
    connecting: 'Conectando…',
    attach: 'Anexar',
    removeAttachment: 'Remover',
    addCaption: 'Adicione uma legenda…',
    bold: 'Negrito',
    italic: 'Itálico',
    strikethrough: 'Tachado',
    code: 'Código',
    link: 'Link',
    thinking: 'Pensando…',
    reasoning: 'Raciocínio',
    sources: 'Fontes',
    previousVersion: 'Versão anterior',
    nextVersion: 'Próxima versão',
    video: 'Vídeo',
    playVideo: 'Reproduzir vídeo',
    transcribe: 'Transcrever',
    transcribing: 'Transcrevendo…',
    checklist: 'Lista de tarefas',
    view: 'Ver',
    paymentRequest: 'Pedido de pagamento',
    paymentSent: 'Pagamento enviado',
    pay: 'Pagar',
    decline: 'Recusar',
    paymentPending: 'Pendente',
    paymentPaid: 'Pago',
    paymentDeclined: 'Recusado',
    paymentCancelled: 'Cancelado',
    voiceCall: 'Chamada de voz',
    videoCall: 'Chamada de vídeo',
    missedCall: 'Perdida',
    declinedCall: 'Recusada',
    callBack: 'Retornar',
    roleOwner: 'Proprietário',
    roleAdmin: 'Admin',
    roleModerator: 'Mod',
    sendMessage: 'Mensagem',
    membersTitle: 'Membros',
    media: 'Mídia',
    files: 'Arquivos',
    links: 'Links',
    galleryEmpty: 'Nada aqui ainda',
    jumpToDate: 'Ir para data',
    moreActions: 'Mais ações',
    thoughtFor: _thoughtForPt,
    checklistProgress: _checklistProgressPt,
    unreadMentions: _unreadMentionsPt,
    answerComplete: _answerCompletePt,
    spoilerTag: 'Spoiler',
  );

  /// French strings.
  static const ChatLocalizations fr = ChatLocalizations(
    inputHint: 'Message',
    sendButton: 'Envoyer',
    today: "Aujourd'hui",
    yesterday: 'Hier',
    edited: 'modifié',
    you: 'Vous',
    someone: 'Quelqu’un',
    typing: _typingFr,
    copy: 'Copier le texte',
    retry: 'Réessayer',
    failedToSend: 'Non envoyé. Touchez pour réessayer.',
    loadMoreFailed: 'Impossible de charger les anciens messages.',
    scrollToBottom: 'Aller aux derniers messages',
    unreadMessages: _unreadMessagesFr,
    emptyState: 'Pas encore de messages. Dites bonjour !',
    unsupportedMessage: 'Ce type de message n’est pas pris en charge.',
    statusSending: 'Envoi en cours',
    statusSent: 'Envoyé',
    statusDelivered: 'Distribué',
    statusRead: 'Lu',
    statusFailed: 'Échec de l’envoi',
    reply: 'Répondre',
    edit: 'Modifier',
    delete: 'Supprimer',
    cancel: 'Annuler',
    replyingTo: _replyingToFr,
    editingMessage: 'Modification du message',
    unreadSeparator: 'Nouveaux messages',
    quoteUnavailable: 'Message d’origine indisponible',
    addReaction: 'Ajouter une réaction',
    reactionLabel: _reactionLabelFr,
    reactions: 'Réactions',
    spoiler: 'Spoiler. Touchez deux fois pour afficher.',
    photo: 'Photo',
    file: 'Fichier',
    voiceMessage: 'Message vocal',
    poll: 'Vote',
    pollVotes: _pollVotesFr,
    pollSelectOne: 'Choisissez-en une',
    pollSelectMany: 'Choisissez-en une ou plusieurs',
    pollClosed: 'Résultats finaux',
    countdownCompleted: 'C’est l’heure !',
    countdownDays: 'jours',
    countdownHours: 'heures',
    countdownMinutes: 'min',
    countdownSeconds: 's',
    pinnedMessage: 'Message épinglé',
    pin: 'Épingler',
    unpin: 'Désépingler',
    select: 'Sélectionner',
    selectedCount: _selectedCountFr,
    searchHint: 'Rechercher',
    searchNoResults: 'Aucun résultat',
    searchPrevious: 'Résultat précédent',
    searchNext: 'Résultat suivant',
    holdToRecord: 'Maintenez pour enregistrer',
    slideToCancel: 'Glissez pour annuler',
    play: 'Lire',
    pause: 'Pause',
    uploading: 'Téléversement',
    close: 'Fermer',
    mentionSuggestions: 'Suggestions de mention',
    survey: 'Sondage',
    surveyQuestions: _surveyQuestionsFr,
    surveyResponses: _surveyResponsesFr,
    surveyAnswer: 'Répondre',
    surveyAnswered: 'Répondu',
    surveyClosed: 'Fermé',
    surveyStep: _surveyStepFr,
    surveyNext: 'Suivant',
    surveyBack: 'Retour',
    surveySubmit: 'Envoyer',
    surveyOptional: 'Facultatif',
    surveyTextHint: 'Votre réponse',
    npsLow: 'Peu probable',
    npsHigh: 'Très probable',
    threadReplies: _threadRepliesFr,
    seenBy: _seenByFr,
    messageInfo: 'Infos',
    readBy: 'Lu par',
    forward: 'Transférer',
    forwardedFrom: _forwardedFromFr,
    expiresIn: _expiresInFr,
    online: 'en ligne',
    lastSeen: _lastSeenFr,
    justNow: 'à l’instant',
    minutesAgo: _minutesAgoFr,
    todayAt: _todayAtFr,
    yesterdayAt: _yesterdayAtFr,
    members: _membersFr,
    emoji: 'Emoji',
    keyboard: 'Clavier',
    searchEmoji: 'Rechercher un emoji',
    emojiCategories: _emojiCategoriesFr,
    moreReactions: 'Plus de réactions',
    typingShort: 'écrit…',
    regenerate: 'Régénérer',
    goodResponse: 'Bonne réponse',
    badResponse: 'Mauvaise réponse',
    stopGenerating: 'Arrêter',
    copyCode: 'Copier le code',
    copied: 'Copié',
    translate: 'Traduire',
    translated: 'Traduit',
    showOriginal: 'Voir l’original',
    showTranslation: 'Voir la traduction',
    translating: 'Traduction…',
    translationFailed: 'Traduction impossible',
    location: 'Position',
    liveLocation: 'Position en direct',
    liveUntil: _liveUntilFr,
    event: 'Événement',
    rsvpGoing: 'J’y vais',
    rsvpMaybe: 'Peut-être',
    rsvpNotGoing: 'Je n’y vais pas',
    rsvpSummary: _rsvpSummaryFr,
    contact: 'Contact',
    call: 'Appeler',
    sendEmail: 'E-mail',
    addContact: 'Ajouter',
    sticker: 'Autocollant',
    deleteForEveryone: 'Supprimer pour tous',
    messageDeleted: 'Ce message a été supprimé',
    editHistory: 'Historique des modifications',
    currentVersion: 'Actuelle',
    scheduledFor: _scheduledForFr,
    scheduleMessage: 'Programmer le message',
    sendNow: 'Envoyer maintenant',
    inOneHour: 'Dans 1 heure',
    tonight: 'Ce soir',
    tomorrowMorning: 'Demain matin',
    pickDateTime: 'Choisir la date et l’heure',
    readOnly: 'Seuls les administrateurs peuvent envoyer des messages',
    slowModeWait: _slowModeWaitFr,
    report: 'Signaler',
    block: _blockFr,
    save: 'Enregistrer',
    unsave: 'Retirer des enregistrés',
    saved: 'Enregistré',
    statusQueued: 'En attente de réseau',
    offline: 'En attente de réseau…',
    connecting: 'Connexion…',
    attach: 'Joindre',
    removeAttachment: 'Retirer',
    addCaption: 'Ajouter une légende…',
    bold: 'Gras',
    italic: 'Italique',
    strikethrough: 'Barré',
    code: 'Code',
    link: 'Lien',
    thinking: 'Réflexion…',
    reasoning: 'Raisonnement',
    sources: 'Sources',
    previousVersion: 'Version précédente',
    nextVersion: 'Version suivante',
    video: 'Vidéo',
    playVideo: 'Lire la vidéo',
    transcribe: 'Transcrire',
    transcribing: 'Transcription…',
    checklist: 'Liste de tâches',
    view: 'Voir',
    paymentRequest: 'Demande de paiement',
    paymentSent: 'Paiement envoyé',
    pay: 'Payer',
    decline: 'Refuser',
    paymentPending: 'En attente',
    paymentPaid: 'Payé',
    paymentDeclined: 'Refusé',
    paymentCancelled: 'Annulé',
    voiceCall: 'Appel vocal',
    videoCall: 'Appel vidéo',
    missedCall: 'Manqué',
    declinedCall: 'Refusé',
    callBack: 'Rappeler',
    roleOwner: 'Propriétaire',
    roleAdmin: 'Admin',
    roleModerator: 'Modo',
    sendMessage: 'Message',
    membersTitle: 'Membres',
    media: 'Médias',
    files: 'Fichiers',
    links: 'Liens',
    galleryEmpty: 'Rien pour l’instant',
    jumpToDate: 'Aller à une date',
    moreActions: 'Plus d’actions',
    thoughtFor: _thoughtForFr,
    checklistProgress: _checklistProgressFr,
    unreadMentions: _unreadMentionsFr,
    answerComplete: _answerCompleteFr,
    spoilerTag: 'Spoiler',
  );

  /// German strings.
  static const ChatLocalizations de = ChatLocalizations(
    inputHint: 'Nachricht',
    sendButton: 'Senden',
    today: 'Heute',
    yesterday: 'Gestern',
    edited: 'bearbeitet',
    you: 'Du',
    someone: 'Jemand',
    typing: _typingDe,
    copy: 'Text kopieren',
    retry: 'Erneut versuchen',
    failedToSend: 'Nicht gesendet. Tippen, um es erneut zu versuchen.',
    loadMoreFailed: 'Ältere Nachrichten konnten nicht geladen werden.',
    scrollToBottom: 'Zu den neuesten Nachrichten',
    unreadMessages: _unreadMessagesDe,
    emptyState: 'Noch keine Nachrichten. Sag Hallo!',
    unsupportedMessage: 'Dieser Nachrichtentyp wird nicht unterstützt.',
    statusSending: 'Wird gesendet',
    statusSent: 'Gesendet',
    statusDelivered: 'Zugestellt',
    statusRead: 'Gelesen',
    statusFailed: 'Senden fehlgeschlagen',
    reply: 'Antworten',
    edit: 'Bearbeiten',
    delete: 'Löschen',
    cancel: 'Abbrechen',
    replyingTo: _replyingToDe,
    editingMessage: 'Nachricht bearbeiten',
    unreadSeparator: 'Neue Nachrichten',
    quoteUnavailable: 'Ursprüngliche Nachricht nicht verfügbar',
    addReaction: 'Reaktion hinzufügen',
    reactionLabel: _reactionLabelDe,
    reactions: 'Reaktionen',
    spoiler: 'Spoiler. Zum Anzeigen doppelt tippen.',
    photo: 'Foto',
    file: 'Datei',
    voiceMessage: 'Sprachnachricht',
    poll: 'Abstimmung',
    pollVotes: _pollVotesDe,
    pollSelectOne: 'Wähle eine Option',
    pollSelectMany: 'Wähle eine oder mehrere',
    pollClosed: 'Endergebnis',
    countdownCompleted: 'Es ist so weit!',
    countdownDays: 'Tage',
    countdownHours: 'Std.',
    countdownMinutes: 'Min.',
    countdownSeconds: 'Sek.',
    pinnedMessage: 'Angeheftete Nachricht',
    pin: 'Anheften',
    unpin: 'Lösen',
    select: 'Auswählen',
    selectedCount: _selectedCountDe,
    searchHint: 'Suchen',
    searchNoResults: 'Keine Ergebnisse',
    searchPrevious: 'Vorheriges Ergebnis',
    searchNext: 'Nächstes Ergebnis',
    holdToRecord: 'Gedrückt halten zum Aufnehmen',
    slideToCancel: 'Zum Abbrechen wischen',
    play: 'Abspielen',
    pause: 'Pause',
    uploading: 'Wird hochgeladen',
    close: 'Schließen',
    mentionSuggestions: 'Erwähnungsvorschläge',
    survey: 'Umfrage',
    surveyQuestions: _surveyQuestionsDe,
    surveyResponses: _surveyResponsesDe,
    surveyAnswer: 'Teilnehmen',
    surveyAnswered: 'Beantwortet',
    surveyClosed: 'Beendet',
    surveyStep: _surveyStepDe,
    surveyNext: 'Weiter',
    surveyBack: 'Zurück',
    surveySubmit: 'Absenden',
    surveyOptional: 'Optional',
    surveyTextHint: 'Deine Antwort',
    npsLow: 'Unwahrscheinlich',
    npsHigh: 'Sehr wahrscheinlich',
    threadReplies: _threadRepliesDe,
    seenBy: _seenByDe,
    messageInfo: 'Info',
    readBy: 'Gelesen von',
    forward: 'Weiterleiten',
    forwardedFrom: _forwardedFromDe,
    expiresIn: _expiresInDe,
    online: 'online',
    lastSeen: _lastSeenDe,
    justNow: 'gerade eben',
    minutesAgo: _minutesAgoDe,
    todayAt: _todayAtDe,
    yesterdayAt: _yesterdayAtDe,
    members: _membersDe,
    emoji: 'Emoji',
    keyboard: 'Tastatur',
    searchEmoji: 'Emoji suchen',
    emojiCategories: _emojiCategoriesDe,
    moreReactions: 'Weitere Reaktionen',
    typingShort: 'schreibt…',
    regenerate: 'Neu generieren',
    goodResponse: 'Gute Antwort',
    badResponse: 'Schlechte Antwort',
    stopGenerating: 'Stoppen',
    copyCode: 'Code kopieren',
    copied: 'Kopiert',
    translate: 'Übersetzen',
    translated: 'Übersetzt',
    showOriginal: 'Original anzeigen',
    showTranslation: 'Übersetzung anzeigen',
    translating: 'Wird übersetzt…',
    translationFailed: 'Übersetzung fehlgeschlagen',
    location: 'Standort',
    liveLocation: 'Live-Standort',
    liveUntil: _liveUntilDe,
    event: 'Ereignis',
    rsvpGoing: 'Ich komme',
    rsvpMaybe: 'Vielleicht',
    rsvpNotGoing: 'Ich komme nicht',
    rsvpSummary: _rsvpSummaryDe,
    contact: 'Kontakt',
    call: 'Anrufen',
    sendEmail: 'E-Mail',
    addContact: 'Hinzufügen',
    sticker: 'Sticker',
    deleteForEveryone: 'Für alle löschen',
    messageDeleted: 'Diese Nachricht wurde gelöscht',
    editHistory: 'Bearbeitungsverlauf',
    currentVersion: 'Aktuell',
    scheduledFor: _scheduledForDe,
    scheduleMessage: 'Nachricht planen',
    sendNow: 'Jetzt senden',
    inOneHour: 'In 1 Stunde',
    tonight: 'Heute Abend',
    tomorrowMorning: 'Morgen früh',
    pickDateTime: 'Datum und Uhrzeit wählen',
    readOnly: 'Nur Admins können Nachrichten senden',
    slowModeWait: _slowModeWaitDe,
    report: 'Melden',
    block: _blockDe,
    save: 'Speichern',
    unsave: 'Aus Gespeichert entfernen',
    saved: 'Gespeichert',
    statusQueued: 'Wartet auf Netzwerk',
    offline: 'Warte auf Netzwerk…',
    connecting: 'Verbinde…',
    attach: 'Anhängen',
    removeAttachment: 'Entfernen',
    addCaption: 'Bildunterschrift hinzufügen…',
    bold: 'Fett',
    italic: 'Kursiv',
    strikethrough: 'Durchgestrichen',
    code: 'Code',
    link: 'Link',
    thinking: 'Denkt nach…',
    reasoning: 'Überlegungen',
    sources: 'Quellen',
    previousVersion: 'Vorherige Version',
    nextVersion: 'Nächste Version',
    video: 'Video',
    playVideo: 'Video abspielen',
    transcribe: 'Transkribieren',
    transcribing: 'Wird transkribiert…',
    checklist: 'Checkliste',
    view: 'Ansehen',
    paymentRequest: 'Zahlungsanforderung',
    paymentSent: 'Zahlung gesendet',
    pay: 'Bezahlen',
    decline: 'Ablehnen',
    paymentPending: 'Ausstehend',
    paymentPaid: 'Bezahlt',
    paymentDeclined: 'Abgelehnt',
    paymentCancelled: 'Storniert',
    voiceCall: 'Sprachanruf',
    videoCall: 'Videoanruf',
    missedCall: 'Verpasst',
    declinedCall: 'Abgelehnt',
    callBack: 'Zurückrufen',
    roleOwner: 'Inhaber',
    roleAdmin: 'Admin',
    roleModerator: 'Mod',
    sendMessage: 'Nachricht',
    membersTitle: 'Mitglieder',
    media: 'Medien',
    files: 'Dateien',
    links: 'Links',
    galleryEmpty: 'Noch nichts hier',
    jumpToDate: 'Zu Datum springen',
    moreActions: 'Weitere Aktionen',
    thoughtFor: _thoughtForDe,
    checklistProgress: _checklistProgressDe,
    unreadMentions: _unreadMentionsDe,
    answerComplete: _answerCompleteDe,
    spoilerTag: 'Spoiler',
  );

  /// Built-in strings by language code.
  static const Map<String, ChatLocalizations> builtIn = {
    'en': en,
    'es': es,
    'pt': pt,
    'fr': fr,
    'de': de,
  };

  static String _typingPt(List<String> names) => switch (names.length) {
        0 => '',
        1 => '${names[0]} está digitando…',
        2 => '${names[0]} e ${names[1]} estão digitando…',
        _ => '${names[0]} e mais ${names.length - 1} estão digitando…',
      };

  static String _unreadMessagesPt(int count) =>
      count == 1 ? '1 nova mensagem' : '$count novas mensagens';

  static String _replyingToPt(String name) => 'Respondendo a $name';

  static String _reactionLabelPt(String emoji, int count,
          {required bool includesYou}) =>
      includesYou ? '$emoji $count, incluindo você' : '$emoji $count';

  static String _pollVotesPt(int count) =>
      count == 1 ? '1 voto' : '$count votos';

  static String _selectedCountPt(int count) =>
      count == 1 ? '1 selecionada' : '$count selecionadas';

  static String _surveyQuestionsPt(int count) =>
      count == 1 ? '1 pergunta' : '$count perguntas';

  static String _surveyResponsesPt(int count) =>
      count == 1 ? '1 resposta' : '$count respostas';

  static String _surveyStepPt(int current, int total) =>
      'Pergunta $current de $total';

  static String _threadRepliesPt(int count) =>
      count == 1 ? '1 resposta' : '$count respostas';

  static String _seenByPt(List<String> names) => names.length <= 3
      ? 'Vista por ${names.join(', ')}'
      : 'Vista por ${names.take(2).join(', ')} e mais ${names.length - 2}';

  static String _forwardedFromPt(String name) => 'Encaminhada de $name';

  static String _expiresInPt(String name) => 'Desaparece em $name';

  static String _lastSeenPt(String name) => 'visto $name';

  static String _minutesAgoPt(int count) => 'há $count min';

  static String _todayAtPt(String name) => 'hoje às $name';

  static String _yesterdayAtPt(String name) => 'ontem às $name';

  static String _membersPt(int count) =>
      count == 1 ? '1 membro' : '$count membros';

  static String _liveUntilPt(String name) => 'até $name';

  static String _rsvpSummaryPt(int going, int maybe) =>
      maybe == 0 ? '$going vão' : '$going vão · $maybe talvez';

  static String _scheduledForPt(String name) => 'Agendada para $name';

  static String _slowModeWaitPt(String name) => 'Modo lento: aguarde $name';

  static String _blockPt(String name) => 'Bloquear $name';

  static const _emojiCategoriesPt = [
    'Recentes',
    'Carinhas',
    'Pessoas',
    'Natureza',
    'Comida',
    'Atividades',
    'Viagens',
    'Objetos',
    'Símbolos',
    'Bandeiras',
  ];

  static String _typingFr(List<String> names) => switch (names.length) {
        0 => '',
        1 => '${names[0]} écrit…',
        2 => '${names[0]} et ${names[1]} écrivent…',
        _ => '${names[0]} et ${names.length - 1} autres écrivent…',
      };

  static String _unreadMessagesFr(int count) =>
      count == 1 ? '1 nouveau message' : '$count nouveaux messages';

  static String _replyingToFr(String name) => 'Réponse à $name';

  static String _reactionLabelFr(String emoji, int count,
          {required bool includesYou}) =>
      includesYou ? '$emoji $count, dont vous' : '$emoji $count';

  static String _pollVotesFr(int count) =>
      count == 1 ? '1 vote' : '$count votes';

  static String _selectedCountFr(int count) =>
      count == 1 ? '1 sélectionné' : '$count sélectionnés';

  static String _surveyQuestionsFr(int count) =>
      count == 1 ? '1 question' : '$count questions';

  static String _surveyResponsesFr(int count) =>
      count == 1 ? '1 réponse' : '$count réponses';

  static String _surveyStepFr(int current, int total) =>
      'Question $current sur $total';

  static String _threadRepliesFr(int count) =>
      count == 1 ? '1 réponse' : '$count réponses';

  static String _seenByFr(List<String> names) => names.length <= 3
      ? 'Vu par ${names.join(', ')}'
      : 'Vu par ${names.take(2).join(', ')} et ${names.length - 2} autres';

  static String _forwardedFromFr(String name) => 'Transféré de $name';

  static String _expiresInFr(String name) => 'Disparaît dans $name';

  static String _lastSeenFr(String name) => 'vu $name';

  static String _minutesAgoFr(int count) => 'il y a $count min';

  static String _todayAtFr(String name) => 'aujourd’hui à $name';

  static String _yesterdayAtFr(String name) => 'hier à $name';

  static String _membersFr(int count) =>
      count == 1 ? '1 membre' : '$count membres';

  static String _liveUntilFr(String name) => 'jusqu’à $name';

  static String _rsvpSummaryFr(int going, int maybe) =>
      maybe == 0 ? '$going y vont' : '$going y vont · $maybe peut-être';

  static String _scheduledForFr(String name) => 'Programmé pour $name';

  static String _slowModeWaitFr(String name) => 'Mode lent : attendez $name';

  static String _blockFr(String name) => 'Bloquer $name';

  static const _emojiCategoriesFr = [
    'Récents',
    'Smileys',
    'Personnes',
    'Nature',
    'Nourriture',
    'Activités',
    'Voyages',
    'Objets',
    'Symboles',
    'Drapeaux',
  ];

  static String _typingDe(List<String> names) => switch (names.length) {
        0 => '',
        1 => '${names[0]} schreibt…',
        2 => '${names[0]} und ${names[1]} schreiben…',
        _ => '${names[0]} und ${names.length - 1} weitere schreiben…',
      };

  static String _unreadMessagesDe(int count) =>
      count == 1 ? '1 neue Nachricht' : '$count neue Nachrichten';

  static String _replyingToDe(String name) => 'Antwort an $name';

  static String _reactionLabelDe(String emoji, int count,
          {required bool includesYou}) =>
      includesYou ? '$emoji $count, inklusive dir' : '$emoji $count';

  static String _pollVotesDe(int count) =>
      count == 1 ? '1 Stimme' : '$count Stimmen';

  static String _selectedCountDe(int count) => '$count ausgewählt';

  static String _surveyQuestionsDe(int count) =>
      count == 1 ? '1 Frage' : '$count Fragen';

  static String _surveyResponsesDe(int count) =>
      count == 1 ? '1 Antwort' : '$count Antworten';

  static String _surveyStepDe(int current, int total) =>
      'Frage $current von $total';

  static String _threadRepliesDe(int count) =>
      count == 1 ? '1 Antwort' : '$count Antworten';

  static String _seenByDe(List<String> names) => names.length <= 3
      ? 'Gesehen von ${names.join(', ')}'
      : 'Gesehen von ${names.take(2).join(', ')} und ${names.length - 2} weiteren';

  static String _forwardedFromDe(String name) => 'Weitergeleitet von $name';

  static String _expiresInDe(String name) => 'Verschwindet in $name';

  static String _lastSeenDe(String name) => 'zuletzt online $name';

  static String _minutesAgoDe(int count) => 'vor $count Min.';

  static String _todayAtDe(String name) => 'heute um $name';

  static String _yesterdayAtDe(String name) => 'gestern um $name';

  static String _membersDe(int count) =>
      count == 1 ? '1 Mitglied' : '$count Mitglieder';

  static String _liveUntilDe(String name) => 'bis $name';

  static String _rsvpSummaryDe(int going, int maybe) =>
      maybe == 0 ? '$going kommen' : '$going kommen · $maybe vielleicht';

  static String _scheduledForDe(String name) => 'Geplant für $name';

  static String _slowModeWaitDe(String name) => 'Langsamer Modus: warte $name';

  static String _blockDe(String name) => '$name blockieren';

  static const _emojiCategoriesDe = [
    'Zuletzt',
    'Smileys',
    'Personen',
    'Natur',
    'Essen',
    'Aktivitäten',
    'Reisen',
    'Objekte',
    'Symbole',
    'Flaggen',
  ];

  static String _thoughtForEn(int count) => 'Thought for ${count}s';

  static String _thoughtForEs(int count) => 'Pensó durante $count s';

  static String _thoughtForPt(int count) => 'Pensou por $count s';

  static String _thoughtForFr(int count) => 'Réflexion : $count s';

  static String _thoughtForDe(int count) => '$count s nachgedacht';

  static String _checklistProgressEn(int current, int total) =>
      '$current of $total done';

  static String _checklistProgressEs(int current, int total) =>
      '$current de $total hechas';

  static String _checklistProgressPt(int current, int total) =>
      '$current de $total feitas';

  static String _checklistProgressFr(int current, int total) =>
      '$current sur $total faites';

  static String _checklistProgressDe(int current, int total) =>
      '$current von $total erledigt';

  static String _unreadMentionsEn(int count) =>
      count == 1 ? '1 unread mention' : '$count unread mentions';

  static String _unreadMentionsEs(int count) =>
      count == 1 ? '1 mención sin leer' : '$count menciones sin leer';

  static String _unreadMentionsPt(int count) =>
      count == 1 ? '1 menção não lida' : '$count menções não lidas';

  static String _unreadMentionsFr(int count) =>
      count == 1 ? '1 mention non lue' : '$count mentions non lues';

  static String _unreadMentionsDe(int count) =>
      count == 1 ? '1 ungelesene Erwähnung' : '$count ungelesene Erwähnungen';

  static String _answerCompleteEn(String name) => '$name finished answering';
  static String _answerCompleteEs(String name) => '$name terminó de responder';
  static String _answerCompletePt(String name) => '$name terminou de responder';
  static String _answerCompleteFr(String name) => '$name a fini de répondre';
  static String _answerCompleteDe(String name) =>
      '$name hat fertig geantwortet';

  /// Returns the built-in strings for [locale], or [en] if the language is
  /// not bundled.
  static ChatLocalizations forLocale(Locale? locale) =>
      builtIn[locale?.languageCode] ?? en;

  /// Resolves the strings for [context].
  ///
  /// Inside a `ChatView`, returns the strings the view uses. Elsewhere,
  /// returns [forLocale] of the ambient locale.
  static ChatLocalizations of(BuildContext context) {
    final scope = ChatScope.maybeOf(context);
    if (scope != null) return scope.localizations;
    return forLocale(Localizations.maybeLocaleOf(context));
  }

  static String _typingEn(List<String> names) => switch (names.length) {
        0 => '',
        1 => '${names[0]} is typing…',
        2 => '${names[0]} and ${names[1]} are typing…',
        _ => '${names[0]} and ${names.length - 1} others are typing…',
      };

  static String _typingEs(List<String> names) => switch (names.length) {
        0 => '',
        1 => '${names[0]} está escribiendo…',
        2 => '${names[0]} y ${names[1]} están escribiendo…',
        _ => '${names[0]} y ${names.length - 1} más están escribiendo…',
      };

  static String _replyingToEn(String name) => 'Replying to $name';

  static String _replyingToEs(String name) => 'Respondiendo a $name';

  static String _reactionEn(
    String emoji,
    int count, {
    required bool includesYou,
  }) =>
      includesYou ? '$emoji $count, including you' : '$emoji $count';

  static String _reactionEs(
    String emoji,
    int count, {
    required bool includesYou,
  }) =>
      includesYou ? '$emoji $count, incluido tú' : '$emoji $count';

  static String _questionsEn(int n) => n == 1 ? '1 question' : '$n questions';
  static String _questionsEs(int n) => n == 1 ? '1 pregunta' : '$n preguntas';
  static String _responsesEn(int n) => n == 1 ? '1 response' : '$n responses';
  static String _responsesEs(int n) => n == 1 ? '1 respuesta' : '$n respuestas';
  static String _stepEn(int current, int total) =>
      'Question $current of $total';
  static String _stepEs(int current, int total) =>
      'Pregunta $current de $total';
  static String _repliesEn(int n) => n == 1 ? '1 reply' : '$n replies';
  static String _repliesEs(int n) => n == 1 ? '1 respuesta' : '$n respuestas';
  static String _seenByEn(List<String> names) => names.length <= 3
      ? 'Seen by ${names.join(', ')}'
      : 'Seen by ${names.take(2).join(', ')} and ${names.length - 2} others';
  static String _seenByEs(List<String> names) => names.length <= 3
      ? 'Visto por ${names.join(', ')}'
      : 'Visto por ${names.take(2).join(', ')} y ${names.length - 2} más';
  static String _forwardedEn(String name) => 'Forwarded from $name';
  static String _forwardedEs(String name) => 'Reenviado de $name';
  static String _expiresEn(String time) => 'Disappears in $time';
  static String _expiresEs(String time) => 'Desaparece en $time';
  static String _lastSeenEn(String when) => 'last seen $when';
  static String _lastSeenEs(String when) => 'visto $when';
  static String _minutesAgoEn(int n) => '$n min ago';
  static String _minutesAgoEs(int n) => 'hace $n min';
  static String _todayAtEn(String time) => 'today at $time';
  static String _todayAtEs(String time) => 'hoy a las $time';
  static String _yesterdayAtEn(String time) => 'yesterday at $time';
  static String _yesterdayAtEs(String time) => 'ayer a las $time';
  static String _membersEn(int n) => n == 1 ? '1 member' : '$n members';
  static String _membersEs(int n) => n == 1 ? '1 miembro' : '$n miembros';
  static const _emojiCategoriesEn = [
    'Recent',
    'Smileys',
    'People',
    'Nature',
    'Food',
    'Activities',
    'Travel',
    'Objects',
    'Symbols',
    'Flags',
  ];
  static const _emojiCategoriesEs = [
    'Recientes',
    'Caritas',
    'Personas',
    'Naturaleza',
    'Comida',
    'Actividades',
    'Viajes',
    'Objetos',
    'Símbolos',
    'Banderas',
  ];

  static String _liveUntilEn(String time) => 'until $time';
  static String _liveUntilEs(String time) => 'hasta las $time';
  static String _rsvpEn(int going, int maybe) =>
      maybe == 0 ? '$going going' : '$going going · $maybe maybe';
  static String _rsvpEs(int going, int maybe) =>
      maybe == 0 ? '$going asistirán' : '$going asistirán · $maybe tal vez';
  static String _scheduledEn(String time) => 'Scheduled for $time';
  static String _scheduledEs(String time) => 'Programado para $time';
  static String _slowEn(String time) => 'Slow mode: wait $time';
  static String _slowEs(String time) => 'Modo lento: espera $time';
  static String _blockEn(String name) => 'Block $name';
  static String _blockEs(String name) => 'Bloquear a $name';

  static String _votesEn(int count) => count == 1 ? '1 vote' : '$count votes';

  static String _votesEs(int count) => count == 1 ? '1 voto' : '$count votos';

  static String _selectedEn(int count) => '$count selected';

  static String _selectedEs(int count) =>
      count == 1 ? '1 seleccionado' : '$count seleccionados';

  static String _unreadEn(int count) =>
      count == 1 ? '1 new message' : '$count new messages';

  static String _unreadEs(int count) =>
      count == 1 ? '1 mensaje nuevo' : '$count mensajes nuevos';

  /// Returns a copy with the given strings replaced.
  ChatLocalizations copyWith({
    String? inputHint,
    String? sendButton,
    String? today,
    String? yesterday,
    String? edited,
    String? you,
    String? someone,
    ChatTypingLabel? typing,
    String? copy,
    String? retry,
    String? failedToSend,
    String? loadMoreFailed,
    String? scrollToBottom,
    ChatCountLabel? unreadMessages,
    String? emptyState,
    String? unsupportedMessage,
    String? statusSending,
    String? statusSent,
    String? statusDelivered,
    String? statusRead,
    String? statusFailed,
    String? reply,
    String? edit,
    String? delete,
    String? cancel,
    ChatNameLabel? replyingTo,
    String? editingMessage,
    String? unreadSeparator,
    String? quoteUnavailable,
    String? addReaction,
    ChatReactionLabel? reactionLabel,
    String? reactions,
    String? spoiler,
    String? photo,
    String? file,
    String? voiceMessage,
    String? poll,
    ChatCountLabel? pollVotes,
    String? pollSelectOne,
    String? pollSelectMany,
    String? pollClosed,
    String? countdownCompleted,
    String? countdownDays,
    String? countdownHours,
    String? countdownMinutes,
    String? countdownSeconds,
    String? pinnedMessage,
    String? pin,
    String? unpin,
    String? select,
    ChatCountLabel? selectedCount,
    String? searchHint,
    String? searchNoResults,
    String? searchPrevious,
    String? searchNext,
    String? holdToRecord,
    String? slideToCancel,
    String? play,
    String? pause,
    String? uploading,
    String? close,
    String? mentionSuggestions,
    String? survey,
    ChatCountLabel? surveyQuestions,
    ChatCountLabel? surveyResponses,
    String? surveyAnswer,
    String? surveyAnswered,
    String? surveyClosed,
    ChatStepLabel? surveyStep,
    String? surveyNext,
    String? surveyBack,
    String? surveySubmit,
    String? surveyOptional,
    String? surveyTextHint,
    String? npsLow,
    String? npsHigh,
    ChatCountLabel? threadReplies,
    ChatTypingLabel? seenBy,
    String? messageInfo,
    String? readBy,
    String? forward,
    ChatNameLabel? forwardedFrom,
    ChatNameLabel? expiresIn,
    String? online,
    ChatNameLabel? lastSeen,
    String? justNow,
    ChatCountLabel? minutesAgo,
    ChatNameLabel? todayAt,
    ChatNameLabel? yesterdayAt,
    ChatCountLabel? members,
    String? emoji,
    String? keyboard,
    String? searchEmoji,
    List<String>? emojiCategories,
    String? moreReactions,
    String? typingShort,
    String? regenerate,
    String? goodResponse,
    String? badResponse,
    String? stopGenerating,
    String? copyCode,
    String? copied,
    String? translate,
    String? translated,
    String? showOriginal,
    String? showTranslation,
    String? translating,
    String? translationFailed,
    String? location,
    String? liveLocation,
    ChatNameLabel? liveUntil,
    String? event,
    String? rsvpGoing,
    String? rsvpMaybe,
    String? rsvpNotGoing,
    ChatRsvpLabel? rsvpSummary,
    String? contact,
    String? call,
    String? sendEmail,
    String? addContact,
    String? sticker,
    String? deleteForEveryone,
    String? messageDeleted,
    String? editHistory,
    String? currentVersion,
    ChatNameLabel? scheduledFor,
    String? scheduleMessage,
    String? sendNow,
    String? inOneHour,
    String? tonight,
    String? tomorrowMorning,
    String? pickDateTime,
    String? readOnly,
    ChatNameLabel? slowModeWait,
    String? report,
    ChatNameLabel? block,
    String? save,
    String? unsave,
    String? saved,
    String? statusQueued,
    String? offline,
    String? connecting,
    String? attach,
    String? removeAttachment,
    String? addCaption,
    String? bold,
    String? italic,
    String? strikethrough,
    String? code,
    String? link,
    String? thinking,
    String? reasoning,
    String? sources,
    String? previousVersion,
    String? nextVersion,
    String? video,
    String? playVideo,
    String? transcribe,
    String? transcribing,
    String? checklist,
    String? view,
    String? paymentRequest,
    String? paymentSent,
    String? pay,
    String? decline,
    String? paymentPending,
    String? paymentPaid,
    String? paymentDeclined,
    String? paymentCancelled,
    String? voiceCall,
    String? videoCall,
    String? missedCall,
    String? declinedCall,
    String? callBack,
    String? roleOwner,
    String? roleAdmin,
    String? roleModerator,
    String? sendMessage,
    String? membersTitle,
    String? media,
    String? files,
    String? links,
    String? galleryEmpty,
    String? jumpToDate,
    String? moreActions,
    ChatCountLabel? thoughtFor,
    ChatStepLabel? checklistProgress,
    ChatCountLabel? unreadMentions,
    ChatNameLabel? answerComplete,
    String? spoilerTag,
  }) {
    return ChatLocalizations(
      inputHint: inputHint ?? this.inputHint,
      sendButton: sendButton ?? this.sendButton,
      today: today ?? this.today,
      yesterday: yesterday ?? this.yesterday,
      edited: edited ?? this.edited,
      you: you ?? this.you,
      someone: someone ?? this.someone,
      typing: typing ?? this.typing,
      copy: copy ?? this.copy,
      retry: retry ?? this.retry,
      failedToSend: failedToSend ?? this.failedToSend,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      scrollToBottom: scrollToBottom ?? this.scrollToBottom,
      unreadMessages: unreadMessages ?? this.unreadMessages,
      emptyState: emptyState ?? this.emptyState,
      unsupportedMessage: unsupportedMessage ?? this.unsupportedMessage,
      statusSending: statusSending ?? this.statusSending,
      statusSent: statusSent ?? this.statusSent,
      statusDelivered: statusDelivered ?? this.statusDelivered,
      statusRead: statusRead ?? this.statusRead,
      statusFailed: statusFailed ?? this.statusFailed,
      reply: reply ?? this.reply,
      edit: edit ?? this.edit,
      delete: delete ?? this.delete,
      cancel: cancel ?? this.cancel,
      replyingTo: replyingTo ?? this.replyingTo,
      editingMessage: editingMessage ?? this.editingMessage,
      unreadSeparator: unreadSeparator ?? this.unreadSeparator,
      quoteUnavailable: quoteUnavailable ?? this.quoteUnavailable,
      addReaction: addReaction ?? this.addReaction,
      reactionLabel: reactionLabel ?? this.reactionLabel,
      reactions: reactions ?? this.reactions,
      spoiler: spoiler ?? this.spoiler,
      photo: photo ?? this.photo,
      file: file ?? this.file,
      voiceMessage: voiceMessage ?? this.voiceMessage,
      poll: poll ?? this.poll,
      pollVotes: pollVotes ?? this.pollVotes,
      pollSelectOne: pollSelectOne ?? this.pollSelectOne,
      pollSelectMany: pollSelectMany ?? this.pollSelectMany,
      pollClosed: pollClosed ?? this.pollClosed,
      countdownCompleted: countdownCompleted ?? this.countdownCompleted,
      countdownDays: countdownDays ?? this.countdownDays,
      countdownHours: countdownHours ?? this.countdownHours,
      countdownMinutes: countdownMinutes ?? this.countdownMinutes,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      pinnedMessage: pinnedMessage ?? this.pinnedMessage,
      pin: pin ?? this.pin,
      unpin: unpin ?? this.unpin,
      select: select ?? this.select,
      selectedCount: selectedCount ?? this.selectedCount,
      searchHint: searchHint ?? this.searchHint,
      searchNoResults: searchNoResults ?? this.searchNoResults,
      searchPrevious: searchPrevious ?? this.searchPrevious,
      searchNext: searchNext ?? this.searchNext,
      holdToRecord: holdToRecord ?? this.holdToRecord,
      slideToCancel: slideToCancel ?? this.slideToCancel,
      play: play ?? this.play,
      pause: pause ?? this.pause,
      uploading: uploading ?? this.uploading,
      close: close ?? this.close,
      mentionSuggestions: mentionSuggestions ?? this.mentionSuggestions,
      survey: survey ?? this.survey,
      surveyQuestions: surveyQuestions ?? this.surveyQuestions,
      surveyResponses: surveyResponses ?? this.surveyResponses,
      surveyAnswer: surveyAnswer ?? this.surveyAnswer,
      surveyAnswered: surveyAnswered ?? this.surveyAnswered,
      surveyClosed: surveyClosed ?? this.surveyClosed,
      surveyStep: surveyStep ?? this.surveyStep,
      surveyNext: surveyNext ?? this.surveyNext,
      surveyBack: surveyBack ?? this.surveyBack,
      surveySubmit: surveySubmit ?? this.surveySubmit,
      surveyOptional: surveyOptional ?? this.surveyOptional,
      surveyTextHint: surveyTextHint ?? this.surveyTextHint,
      npsLow: npsLow ?? this.npsLow,
      npsHigh: npsHigh ?? this.npsHigh,
      threadReplies: threadReplies ?? this.threadReplies,
      seenBy: seenBy ?? this.seenBy,
      messageInfo: messageInfo ?? this.messageInfo,
      readBy: readBy ?? this.readBy,
      forward: forward ?? this.forward,
      forwardedFrom: forwardedFrom ?? this.forwardedFrom,
      expiresIn: expiresIn ?? this.expiresIn,
      online: online ?? this.online,
      lastSeen: lastSeen ?? this.lastSeen,
      justNow: justNow ?? this.justNow,
      minutesAgo: minutesAgo ?? this.minutesAgo,
      todayAt: todayAt ?? this.todayAt,
      yesterdayAt: yesterdayAt ?? this.yesterdayAt,
      members: members ?? this.members,
      emoji: emoji ?? this.emoji,
      keyboard: keyboard ?? this.keyboard,
      searchEmoji: searchEmoji ?? this.searchEmoji,
      emojiCategories: emojiCategories ?? this.emojiCategories,
      moreReactions: moreReactions ?? this.moreReactions,
      typingShort: typingShort ?? this.typingShort,
      regenerate: regenerate ?? this.regenerate,
      goodResponse: goodResponse ?? this.goodResponse,
      badResponse: badResponse ?? this.badResponse,
      stopGenerating: stopGenerating ?? this.stopGenerating,
      copyCode: copyCode ?? this.copyCode,
      copied: copied ?? this.copied,
      translate: translate ?? this.translate,
      translated: translated ?? this.translated,
      showOriginal: showOriginal ?? this.showOriginal,
      showTranslation: showTranslation ?? this.showTranslation,
      translating: translating ?? this.translating,
      translationFailed: translationFailed ?? this.translationFailed,
      location: location ?? this.location,
      liveLocation: liveLocation ?? this.liveLocation,
      liveUntil: liveUntil ?? this.liveUntil,
      event: event ?? this.event,
      rsvpGoing: rsvpGoing ?? this.rsvpGoing,
      rsvpMaybe: rsvpMaybe ?? this.rsvpMaybe,
      rsvpNotGoing: rsvpNotGoing ?? this.rsvpNotGoing,
      rsvpSummary: rsvpSummary ?? this.rsvpSummary,
      contact: contact ?? this.contact,
      call: call ?? this.call,
      sendEmail: sendEmail ?? this.sendEmail,
      addContact: addContact ?? this.addContact,
      sticker: sticker ?? this.sticker,
      deleteForEveryone: deleteForEveryone ?? this.deleteForEveryone,
      messageDeleted: messageDeleted ?? this.messageDeleted,
      editHistory: editHistory ?? this.editHistory,
      currentVersion: currentVersion ?? this.currentVersion,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      scheduleMessage: scheduleMessage ?? this.scheduleMessage,
      sendNow: sendNow ?? this.sendNow,
      inOneHour: inOneHour ?? this.inOneHour,
      tonight: tonight ?? this.tonight,
      tomorrowMorning: tomorrowMorning ?? this.tomorrowMorning,
      pickDateTime: pickDateTime ?? this.pickDateTime,
      readOnly: readOnly ?? this.readOnly,
      slowModeWait: slowModeWait ?? this.slowModeWait,
      report: report ?? this.report,
      block: block ?? this.block,
      save: save ?? this.save,
      unsave: unsave ?? this.unsave,
      saved: saved ?? this.saved,
      statusQueued: statusQueued ?? this.statusQueued,
      offline: offline ?? this.offline,
      connecting: connecting ?? this.connecting,
      attach: attach ?? this.attach,
      removeAttachment: removeAttachment ?? this.removeAttachment,
      addCaption: addCaption ?? this.addCaption,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      strikethrough: strikethrough ?? this.strikethrough,
      code: code ?? this.code,
      link: link ?? this.link,
      thinking: thinking ?? this.thinking,
      reasoning: reasoning ?? this.reasoning,
      sources: sources ?? this.sources,
      previousVersion: previousVersion ?? this.previousVersion,
      nextVersion: nextVersion ?? this.nextVersion,
      video: video ?? this.video,
      playVideo: playVideo ?? this.playVideo,
      transcribe: transcribe ?? this.transcribe,
      transcribing: transcribing ?? this.transcribing,
      checklist: checklist ?? this.checklist,
      view: view ?? this.view,
      paymentRequest: paymentRequest ?? this.paymentRequest,
      paymentSent: paymentSent ?? this.paymentSent,
      pay: pay ?? this.pay,
      decline: decline ?? this.decline,
      paymentPending: paymentPending ?? this.paymentPending,
      paymentPaid: paymentPaid ?? this.paymentPaid,
      paymentDeclined: paymentDeclined ?? this.paymentDeclined,
      paymentCancelled: paymentCancelled ?? this.paymentCancelled,
      voiceCall: voiceCall ?? this.voiceCall,
      videoCall: videoCall ?? this.videoCall,
      missedCall: missedCall ?? this.missedCall,
      declinedCall: declinedCall ?? this.declinedCall,
      callBack: callBack ?? this.callBack,
      roleOwner: roleOwner ?? this.roleOwner,
      roleAdmin: roleAdmin ?? this.roleAdmin,
      roleModerator: roleModerator ?? this.roleModerator,
      sendMessage: sendMessage ?? this.sendMessage,
      membersTitle: membersTitle ?? this.membersTitle,
      media: media ?? this.media,
      files: files ?? this.files,
      links: links ?? this.links,
      galleryEmpty: galleryEmpty ?? this.galleryEmpty,
      jumpToDate: jumpToDate ?? this.jumpToDate,
      moreActions: moreActions ?? this.moreActions,
      thoughtFor: thoughtFor ?? this.thoughtFor,
      checklistProgress: checklistProgress ?? this.checklistProgress,
      unreadMentions: unreadMentions ?? this.unreadMentions,
      answerComplete: answerComplete ?? this.answerComplete,
      spoilerTag: spoilerTag ?? this.spoilerTag,
    );
  }

  /// Names of the strings in this object that are still the ones of
  /// [base], English by default.
  ///
  /// Use it while writing a translation, for example in a test or an
  /// `assert`, to find what you missed:
  ///
  /// ```dart
  /// assert(() {
  ///   final missing = arabic.untranslatedFields();
  ///   if (missing.isNotEmpty) debugPrint('Untranslated: $missing');
  ///   return true;
  /// }());
  /// ```
  ///
  /// Some strings are the same in several languages, such as "Spoiler";
  /// they are listed too.
  List<String> untranslatedFields({ChatLocalizations base = en}) {
    final mine = _fields();
    final theirs = base._fields();
    return [
      for (final MapEntry(:key, :value) in mine.entries)
        if (_sameValue(value, theirs[key])) key,
    ];
  }

  static bool _sameValue(Object? a, Object? b) {
    if (a is List<String> && b is List<String>) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return false;
      }
      return true;
    }
    return a == b;
  }

  // Every field, by name. A test checks that none is missing.
  Map<String, Object?> _fields() => {
        'inputHint': inputHint,
        'sendButton': sendButton,
        'today': today,
        'yesterday': yesterday,
        'edited': edited,
        'you': you,
        'someone': someone,
        'typing': typing,
        'copy': copy,
        'retry': retry,
        'failedToSend': failedToSend,
        'loadMoreFailed': loadMoreFailed,
        'scrollToBottom': scrollToBottom,
        'unreadMessages': unreadMessages,
        'emptyState': emptyState,
        'unsupportedMessage': unsupportedMessage,
        'statusSending': statusSending,
        'statusSent': statusSent,
        'statusDelivered': statusDelivered,
        'statusRead': statusRead,
        'statusFailed': statusFailed,
        'reply': reply,
        'edit': edit,
        'delete': delete,
        'cancel': cancel,
        'replyingTo': replyingTo,
        'editingMessage': editingMessage,
        'unreadSeparator': unreadSeparator,
        'quoteUnavailable': quoteUnavailable,
        'addReaction': addReaction,
        'reactionLabel': reactionLabel,
        'reactions': reactions,
        'spoiler': spoiler,
        'photo': photo,
        'file': file,
        'voiceMessage': voiceMessage,
        'poll': poll,
        'pollVotes': pollVotes,
        'pollSelectOne': pollSelectOne,
        'pollSelectMany': pollSelectMany,
        'pollClosed': pollClosed,
        'countdownCompleted': countdownCompleted,
        'countdownDays': countdownDays,
        'countdownHours': countdownHours,
        'countdownMinutes': countdownMinutes,
        'countdownSeconds': countdownSeconds,
        'pinnedMessage': pinnedMessage,
        'pin': pin,
        'unpin': unpin,
        'select': select,
        'selectedCount': selectedCount,
        'searchHint': searchHint,
        'searchNoResults': searchNoResults,
        'searchPrevious': searchPrevious,
        'searchNext': searchNext,
        'holdToRecord': holdToRecord,
        'slideToCancel': slideToCancel,
        'play': play,
        'pause': pause,
        'uploading': uploading,
        'close': close,
        'mentionSuggestions': mentionSuggestions,
        'survey': survey,
        'surveyQuestions': surveyQuestions,
        'surveyResponses': surveyResponses,
        'surveyAnswer': surveyAnswer,
        'surveyAnswered': surveyAnswered,
        'surveyClosed': surveyClosed,
        'surveyStep': surveyStep,
        'surveyNext': surveyNext,
        'surveyBack': surveyBack,
        'surveySubmit': surveySubmit,
        'surveyOptional': surveyOptional,
        'surveyTextHint': surveyTextHint,
        'npsLow': npsLow,
        'npsHigh': npsHigh,
        'threadReplies': threadReplies,
        'seenBy': seenBy,
        'messageInfo': messageInfo,
        'readBy': readBy,
        'forward': forward,
        'forwardedFrom': forwardedFrom,
        'expiresIn': expiresIn,
        'online': online,
        'lastSeen': lastSeen,
        'justNow': justNow,
        'minutesAgo': minutesAgo,
        'todayAt': todayAt,
        'yesterdayAt': yesterdayAt,
        'members': members,
        'emoji': emoji,
        'keyboard': keyboard,
        'searchEmoji': searchEmoji,
        'emojiCategories': emojiCategories,
        'moreReactions': moreReactions,
        'typingShort': typingShort,
        'regenerate': regenerate,
        'goodResponse': goodResponse,
        'badResponse': badResponse,
        'stopGenerating': stopGenerating,
        'copyCode': copyCode,
        'copied': copied,
        'translate': translate,
        'translated': translated,
        'showOriginal': showOriginal,
        'showTranslation': showTranslation,
        'translating': translating,
        'translationFailed': translationFailed,
        'location': location,
        'liveLocation': liveLocation,
        'liveUntil': liveUntil,
        'event': event,
        'rsvpGoing': rsvpGoing,
        'rsvpMaybe': rsvpMaybe,
        'rsvpNotGoing': rsvpNotGoing,
        'rsvpSummary': rsvpSummary,
        'contact': contact,
        'call': call,
        'sendEmail': sendEmail,
        'addContact': addContact,
        'sticker': sticker,
        'deleteForEveryone': deleteForEveryone,
        'messageDeleted': messageDeleted,
        'editHistory': editHistory,
        'currentVersion': currentVersion,
        'scheduledFor': scheduledFor,
        'scheduleMessage': scheduleMessage,
        'sendNow': sendNow,
        'inOneHour': inOneHour,
        'tonight': tonight,
        'tomorrowMorning': tomorrowMorning,
        'pickDateTime': pickDateTime,
        'readOnly': readOnly,
        'slowModeWait': slowModeWait,
        'report': report,
        'block': block,
        'save': save,
        'unsave': unsave,
        'saved': saved,
        'statusQueued': statusQueued,
        'offline': offline,
        'connecting': connecting,
        'attach': attach,
        'removeAttachment': removeAttachment,
        'addCaption': addCaption,
        'bold': bold,
        'italic': italic,
        'strikethrough': strikethrough,
        'code': code,
        'link': link,
        'thinking': thinking,
        'reasoning': reasoning,
        'sources': sources,
        'previousVersion': previousVersion,
        'nextVersion': nextVersion,
        'video': video,
        'playVideo': playVideo,
        'transcribe': transcribe,
        'transcribing': transcribing,
        'checklist': checklist,
        'view': view,
        'paymentRequest': paymentRequest,
        'paymentSent': paymentSent,
        'pay': pay,
        'decline': decline,
        'paymentPending': paymentPending,
        'paymentPaid': paymentPaid,
        'paymentDeclined': paymentDeclined,
        'paymentCancelled': paymentCancelled,
        'voiceCall': voiceCall,
        'videoCall': videoCall,
        'missedCall': missedCall,
        'declinedCall': declinedCall,
        'callBack': callBack,
        'roleOwner': roleOwner,
        'roleAdmin': roleAdmin,
        'roleModerator': roleModerator,
        'sendMessage': sendMessage,
        'membersTitle': membersTitle,
        'media': media,
        'files': files,
        'links': links,
        'galleryEmpty': galleryEmpty,
        'jumpToDate': jumpToDate,
        'moreActions': moreActions,
        'thoughtFor': thoughtFor,
        'checklistProgress': checklistProgress,
        'unreadMentions': unreadMentions,
        'answerComplete': answerComplete,
        'spoilerTag': spoilerTag,
      };
}
