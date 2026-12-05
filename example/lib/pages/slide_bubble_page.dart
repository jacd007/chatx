import 'package:chatx/chatx.dart';
import 'package:flutter/material.dart';

import '../fake_backend.dart';

const _leo = ChatUser(id: 'leo', name: 'Leo Marín', role: ChatRole.admin);
const _sofia = ChatUser(id: 'sofia3', name: 'Sofía');

/// The slide bubble: author name inside the bubble, optional inside avatar,
/// gradients, a slot before the time and a two-way swipe.
class SlideBubblePage extends StatefulWidget {
  const SlideBubblePage({super.key});

  @override
  State<SlideBubblePage> createState() => _SlideBubblePageState();
}

class _SlideBubblePageState extends State<SlideBubblePage> {
  bool _avatarInside = true;
  bool _gradient = true;
  bool _customName = false;
  bool _translate = true;

  late final ChatController _controller = ChatController(
    messages: [
      for (final (i, (author, text)) in const [
        (_leo, 'Ferry leaves at 9:10, pier 3. Bring cash for the lockers.'),
        (_leo, 'Swipe any bubble: right to reply, left to star it ⭐'),
        (_sofia, '¿Alguien lleva protector solar?'),
        (me, 'I have two, no worries.'),
        (me, 'Saving us seats on the top deck 🌊'),
        (ana, 'Running 5 minutes late!'),
      ].indexed)
        TextMessage(
          id: 's$i',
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

  ChatSlideBubbleStyle _style(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ChatSlideBubbleStyle(
      outgoingColor: const Color(0xFFC2410C),
      outgoingGradient: _gradient
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE2725B), Color(0xFFC2410C)],
            )
          : null,
      outgoingTextStyle: const TextStyle(color: Colors.white),
      incomingColor: dark ? const Color(0xFF2B2622) : const Color(0xFFF3EDE3),
      incomingTextStyle: TextStyle(
        color: dark ? const Color(0xFFF3EDE3) : const Color(0xFF2B2622),
      ),
      radius: 18,
      groupedRadius: 6,
      readStatusColor: const Color(0xFFFDE68A),
      authorColors: const [
        Color(0xFF0F766E),
        Color(0xFFB45309),
        Color(0xFF4D7C0F),
      ],
      avatarPlacement: _avatarInside
          ? ChatSlideAvatarPlacement.inside
          : ChatSlideAvatarPlacement.outside,
      insideAvatarSize: 24,
      authorBuilder: _customName
          ? (context, author, details) => Text(
                '@${author.name?.split(' ').first.toLowerCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: Color(0xFFB45309),
                ),
              )
          : null,
      footerLeadingBuilder: _translate
          ? (context, details) =>
              details.isOutgoing || details.message.author != _sofia
                  ? null
                  : Text(
                      'Translate',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        color: dark
                            ? const Color(0xFFFDBA74)
                            : const Color(0xFFC2410C),
                      ),
                    )
          : null,
    );
  }

  void _star(ChatMessage message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Starred: ${(message as TextMessage).text}')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Scaffold(
      appBar: AppBar(title: const Text('Slide bubble')),
      body: Column(
        children: [
          Expanded(
            child: ChatView(
              controller: _controller,
              currentUser: me,
              inputEnabled: false,
              onSend: (_) {},
              slideBubble: _style(brightness),
              swipeActions: ChatSwipeActions(
                towardEnd: const ChatSwipeAction.reply(
                  color: Color(0xFFC2410C),
                ),
                towardStart: ChatSwipeAction(
                  icon: Icons.star_rounded,
                  label: 'Star',
                  color: const Color(0xFFB45309),
                  onTriggered: _star,
                ),
              ),
              builders: ChatBuilders(
                inputBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilterChip(
                    label: const Text('Avatar inside'),
                    selected: _avatarInside,
                    onSelected: (v) => setState(() => _avatarInside = v),
                  ),
                  FilterChip(
                    label: const Text('Gradient'),
                    selected: _gradient,
                    onSelected: (v) => setState(() => _gradient = v),
                  ),
                  FilterChip(
                    label: const Text('Custom name'),
                    selected: _customName,
                    onSelected: (v) => setState(() => _customName = v),
                  ),
                  FilterChip(
                    label: const Text('Footer slot'),
                    selected: _translate,
                    onSelected: (v) => setState(() => _translate = v),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
