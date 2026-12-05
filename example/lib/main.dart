import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/all_features_page.dart';
import 'features/feature_catalog_page.dart';
import 'pages/ai_streaming_page.dart';
import 'pages/announcements_page.dart';
import 'pages/workspace_page.dart';
import 'pages/basic_chat_page.dart';
import 'pages/bubble_styles_page.dart';
import 'pages/community_page.dart';
import 'pages/custom_look_page.dart';
import 'pages/link_previews_page.dart';
import 'pages/media_page.dart';
import 'pages/pagination_page.dart';
import 'pages/slide_bubble_page.dart';
import 'pages/support_bot_page.dart';

void main() => runApp(const ChatxExampleApp());

class ChatxExampleApp extends StatelessWidget {
  const ChatxExampleApp({super.key});

  static const _seed = Color(0xFF0F766E);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'chatx',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _seed),
      darkTheme: ThemeData(colorSchemeSeed: _seed, brightness: Brightness.dark),
      // Dates and times inside chatx follow MaterialLocalizations.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('en'),
        Locale('es'),
        Locale('pt'),
        Locale('fr'),
        Locale('de'),
      ],
      home: const DemoListPage(),
    );
  }
}

class DemoListPage extends StatelessWidget {
  const DemoListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final demos = <(String, String, IconData, WidgetBuilder)>[
      (
        'All features',
        'Every chatx feature in one conversation',
        Icons.all_inclusive,
        (_) => const AllFeaturesPage(),
      ),
      (
        'Feature catalog',
        'Each feature on its own, in a small working demo',
        Icons.apps,
        (_) => const FeatureCatalogPage(),
      ),
      (
        'Basic chat',
        'Swipe to reply, reactions, popup menu, edit',
        Icons.forum_outlined,
        (_) => const BasicChatPage(),
      ),
      (
        'Media & files',
        'Video, transcripts, attachments, location, stickers',
        Icons.perm_media_outlined,
        (_) => const MediaPage(),
      ),
      (
        'Community',
        'Survey, event, translation, moderation, threads',
        Icons.groups_outlined,
        (_) => const CommunityPage(),
      ),
      (
        'Support bot',
        'Buttons, quick replies, disappearing code',
        Icons.support_agent_outlined,
        (_) => const SupportBotPage(),
      ),
      (
        'Workspace',
        'Roles, members, gallery, checklist, calls, offline',
        Icons.work_outline_rounded,
        (_) => const WorkspacePage(),
      ),
      (
        'Announcements',
        'Read-only channel, saved messages',
        Icons.campaign_outlined,
        (_) => const AnnouncementsPage(),
      ),
      (
        'AI streaming',
        'Reasoning, tools, sources, versions, code',
        Icons.auto_awesome_outlined,
        (_) => const AiStreamingPage(),
      ),
      (
        'Bubble styles',
        'Tail, radius, shadow and outline',
        Icons.chat_bubble_outline,
        (_) => const BubbleStylesPage(),
      ),
      (
        'Slide bubble',
        'Name inside, gradients, two-way swipe',
        Icons.swipe_outlined,
        (_) => const SlideBubblePage(),
      ),
      (
        'Link previews',
        'Resolver, card layouts, preview while typing',
        Icons.link,
        (_) => const LinkPreviewsPage(),
      ),
      (
        'Custom look',
        'Theme, builders, custom messages, actions',
        Icons.palette_outlined,
        (_) => const CustomLookPage(),
      ),
      (
        'Infinite history',
        'Load older messages while scrolling',
        Icons.history,
        (_) => const PaginationPage(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('chatx demos')),
      body: ListView(
        children: [
          for (final (title, subtitle, icon, builder) in demos)
            ListTile(
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: builder),
              ),
            ),
        ],
      ),
    );
  }
}
