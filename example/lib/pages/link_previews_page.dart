import 'package:chatx/chatx.dart';
import 'package:flutter/material.dart';

import '../fake_backend.dart';

const _harbor = 'https://harbor.example/ferry';
const _trail = 'https://trails.example/coastal-walk';
const _clip = 'https://video.example/watch?v=sunset';

/// Previews a demo "backend" knows. Any other link has no preview.
const _known = {
  _harbor: ChatLinkPreview(
    url: _harbor,
    siteName: 'Harbor Lines',
    title: 'Island ferry: times and tickets',
    description: 'Daily departures from pier 3. Lockers and bike racks on '
        'the top deck.',
    imageUri: 'asset:ocean',
    imageWidth: 1200,
    imageHeight: 630,
    faviconUri: 'asset:card',
  ),
  _trail: ChatLinkPreview(
    url: _trail,
    siteName: 'Trails',
    title: 'Coastal walk, 6 km',
    description: 'Easy loop through the dunes with two viewpoints.',
    imageUri: 'asset:dunes',
    imageWidth: 600,
    imageHeight: 600,
  ),
  _clip: ChatLinkPreview(
    url: _clip,
    siteName: 'Video',
    title: 'Sunset from the top deck',
    imageUri: 'asset:sunset',
    imageWidth: 1280,
    imageHeight: 720,
    isVideo: true,
  ),
};

/// Automatic link previews: a resolver, card layouts and the preview above
/// the input. Type a link such as https://trails.example/coastal-walk.
class LinkPreviewsPage extends StatefulWidget {
  const LinkPreviewsPage({super.key});

  @override
  State<LinkPreviewsPage> createState() => _LinkPreviewsPageState();
}

class _LinkPreviewsPageState extends State<LinkPreviewsPage> {
  ChatLinkPreviewLayout _layout = ChatLinkPreviewLayout.auto;
  bool _realFetch = false;
  bool _hideUrl = true;

  static const _fetcher = ChatLinkPreviewFetcher();

  late final ChatController _controller = ChatController(
    messages: [
      for (final (i, (author, text)) in const [
        (ana, 'Tickets are here: $_harbor'),
        (me, _trail),
        (ana, 'Look what I filmed yesterday $_clip'),
      ].indexed)
        TextMessage(
          id: 'l$i',
          author: author,
          createdAt: DateTime.now().add(Duration(seconds: i)),
          text: text,
          status: author == me ? MessageStatus.read : null,
        ),
    ],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Stands in for a call to your backend.
  Future<ChatLinkPreview?> _demoResolver(Uri url) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return _known[url.toString()];
  }

  void _send(ChatOutgoing outgoing) {
    if (outgoing
        case OutgoingText(
          :final text,
          :final linkPreview,
          :final linkPreviewDismissed,
        )) {
      _controller.insert(TextMessage(
        id: newId(),
        author: me,
        createdAt: DateTime.now(),
        text: text,
        linkPreview: linkPreview,
        hideLinkPreview: linkPreviewDismissed,
        status: MessageStatus.sent,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Link previews')),
      body: Column(
        children: [
          Expanded(
            child: ChatView(
              // A new state starts with an empty preview cache.
              key: ValueKey(_realFetch),
              controller: _controller,
              currentUser: me,
              onSend: _send,
              onLinkTap: (url) => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text('Open $url'))),
              builders: const ChatBuilders(imageProviderBuilder: demoImage),
              linkPreviews: ChatLinkPreviewOptions(
                // The built-in fetcher downloads pages on the device. Read its
                // "Security and privacy" notes before using it.
                resolver: _realFetch ? _fetcher.call : _demoResolver,
                style: ChatLinkPreviewStyle(
                  layout: _layout,
                  hideUrlWhenAlone: _hideUrl,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<ChatLinkPreviewLayout>(
                  segments: const [
                    ButtonSegment(
                      value: ChatLinkPreviewLayout.auto,
                      label: Text('Auto'),
                    ),
                    ButtonSegment(
                      value: ChatLinkPreviewLayout.compact,
                      label: Text('Compact'),
                    ),
                    ButtonSegment(
                      value: ChatLinkPreviewLayout.large,
                      label: Text('Large'),
                    ),
                  ],
                  selected: {_layout},
                  onSelectionChanged: (value) =>
                      setState(() => _layout = value.single),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Hide lone URL'),
                      selected: _hideUrl,
                      onSelected: (v) => setState(() => _hideUrl = v),
                    ),
                    if (ChatLinkPreviewFetcher.isSupported)
                      FilterChip(
                        label: const Text('Real fetch'),
                        selected: _realFetch,
                        onSelected: (v) => setState(() => _realFetch = v),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
