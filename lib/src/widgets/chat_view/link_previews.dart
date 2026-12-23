part of '../chat_view.dart';

/// Link of the input and its preview, `null` while it loads.
@immutable
class _ComposerLinkState {
  const _ComposerLinkState(this.url, this.preview);

  final Uri url;
  final ChatLinkPreview? preview;
}

/// Text of a message (or caption) with the preview of its first link.
///
/// Uses the preview set on the message when there is one. Otherwise, and
/// when the view has a resolver, it resolves the first link through the
/// shared cache, showing a skeleton meanwhile and nothing if there is no
/// preview.
class _LinkPreviewSlot extends StatefulWidget {
  const _LinkPreviewSlot({
    required this.state,
    required this.details,
    required this.text,
    required this.textWidget,
    required this.messagePreview,
    required this.textColor,
    required this.accent,
    required this.maxWidth,
    this.between = const [],
  });

  final _ChatViewState state;
  final ChatMessageDetails details;

  /// Raw text where the link is looked for.
  final String text;

  /// The rendered text, hidden when the style asks for it.
  final Widget textWidget;

  /// Preview set on the message, which always wins.
  final ChatLinkPreview? messagePreview;
  final Color textColor;
  final Color accent;
  final double maxWidth;

  /// Widgets between the text and the card, such as bot buttons.
  final List<Widget> between;

  @override
  State<_LinkPreviewSlot> createState() => _LinkPreviewSlotState();
}

class _LinkPreviewSlotState extends State<_LinkPreviewSlot> {
  Uri? _link;

  // The result for [_link] once it is known, kept here too: the shared
  // cache can drop it to make room for other links, and asking again would
  // make rows that share a small cache push each other out forever.
  ({ChatLinkPreview? preview})? _result;

  LinkPreviewCache get _cache => widget.state._linkPreviewCache;

  bool get _hidden {
    final message = widget.details.message;
    return message is TextMessage && message.hideLinkPreview;
  }

  bool get _auto {
    final message = widget.details.message;
    return !_hidden &&
        widget.messagePreview == null &&
        !(message is TextMessage && message.isStreaming) &&
        widget.state._resolvesPreviewsOf(message);
  }

  @override
  void initState() {
    super.initState();
    _cache.addListener(_onCache);
    _update();
  }

  @override
  void didUpdateWidget(_LinkPreviewSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.messagePreview != widget.messagePreview ||
        oldWidget.details.message != widget.details.message) {
      _update();
    }
  }

  @override
  void dispose() {
    _cache.removeListener(_onCache);
    super.dispose();
  }

  void _update() {
    final view = widget.state.widget;
    final link = firstPreviewableLink(widget.text, view.linkPolicy);
    if (link != _link) _result = null;
    _link = link;
    if (link == null || !_auto) return;
    final resolver = view.linkPreviews!.resolver!;
    if (_cache.isResolved(link)) {
      final preview = _cache.get(link);
      _result = (preview: preview);
      _report(preview);
    } else if (_result == null) {
      _cache.resolve(link, resolver);
    }
  }

  void _onCache() {
    final link = _link;
    if (link == null || !_auto || _result != null) return;
    if (!_cache.isResolved(link)) return;
    final preview = _cache.get(link);
    _result = (preview: preview);
    _report(preview);
    if (mounted) setState(() {});
  }

  void _report(ChatLinkPreview? preview) {
    if (preview == null) return;
    final message = widget.details.message;
    // Not during build: the callback may update the controller.
    scheduleMicrotask(() => widget.state._reportPreview(message, preview));
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.state._linkPreviewStyle;
    final link = _link;
    ChatLinkPreview? preview = _hidden ? null : widget.messagePreview;
    var loading = false;
    if (preview == null && link != null && _auto) {
      final result = _result;
      if (result != null) {
        preview = result.preview;
      } else {
        loading = true;
      }
    }

    final previewLink = link ?? Uri.tryParse(preview?.url ?? '');
    final hideText = preview != null &&
        style.hideUrlWhenAlone &&
        previewLink != null &&
        isOnlyLink(widget.text, previewLink);
    final Widget? card = preview != null
        ? _LinkPreviewCard(
            view: widget.state.widget,
            preview: preview,
            details: widget.details,
            textColor: widget.textColor,
            accent: widget.accent,
            maxWidth: widget.maxWidth,
          )
        : loading
            ? _LinkPreviewSkeleton(
                color: widget.textColor,
                maxWidth: widget.maxWidth,
              )
            : null;
    if (card == null && widget.between.isEmpty) return widget.textWidget;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!hideText) widget.textWidget,
        ...widget.between,
        if (card != null) ...[
          if (!hideText || widget.between.isNotEmpty) const SizedBox(height: 8),
          card,
        ],
      ],
    );
  }
}

/// Card with the site, title, description and image of a link.
class _LinkPreviewCard extends StatelessWidget {
  const _LinkPreviewCard({
    required this.view,
    required this.preview,
    required this.details,
    required this.textColor,
    required this.accent,
    required this.maxWidth,
    this.interactive = true,
    this.compactOverride = false,
  });

  final ChatView view;
  final ChatLinkPreview preview;

  /// `null` for the preview above the input.
  final ChatMessageDetails? details;
  final Color textColor;
  final Color accent;
  final double maxWidth;

  /// Whether tapping opens the link.
  final bool interactive;

  /// Forces the compact layout, for the small preview above the input.
  final bool compactOverride;

  @override
  Widget build(BuildContext context) {
    final builder = view.linkPreviews?.builder;
    if (builder != null) return builder(context, preview, details);

    final style = view.linkPreviews?.style ?? const ChatLinkPreviewStyle();
    final layout = compactOverride && preview.imageUri != null
        ? ChatLinkPreviewLayout.compact
        : style.layoutFor(preview);
    final uri = view.linkPolicy.resolve(preview.url);
    final onLinkTap = view.onLinkTap;
    final site = preview.siteName ?? uri?.host ?? preview.url;
    final textTheme = Theme.of(context).textTheme;
    final accentColor = style.accentColor ?? accent;
    final image = preview.imageUri;
    final favicon = style.showFavicon ? preview.faviconUri : null;

    final siteRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (favicon != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Image(
              key: const Key('chatx_link_preview_favicon'),
              image: _imageProvider(context, view, favicon, displayWidth: 14),
              width: 14,
              height: 14,
              fit: BoxFit.cover,
              errorBuilder: (context, _, __) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            site,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium
                ?.copyWith(color: accentColor, fontWeight: FontWeight.w700)
                .merge(style.siteStyle),
          ),
        ),
      ],
    );
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        siteRow,
        if (preview.title != null)
          Text(
            preview.title!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium
                ?.copyWith(color: textColor, fontWeight: FontWeight.w700)
                .merge(style.titleStyle),
          ),
        if (preview.description != null)
          Text(
            preview.description!,
            maxLines: layout == ChatLinkPreviewLayout.compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall
                ?.copyWith(color: textColor.withValues(alpha: 0.8))
                .merge(style.descriptionStyle),
          ),
      ],
    );

    Widget picture(double width, {double? height, double radius = 8}) {
      final provider =
          _imageProvider(context, view, image!, displayWidth: width);
      Widget child = Image(
        key: const Key('chatx_link_preview_image'),
        image: provider,
        // Wide images take the width of the card, not more.
        width: height == null ? null : width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, _, __) =>
            SizedBox(width: width, height: height),
      );
      if (height == null) child = AspectRatio(aspectRatio: 1.91, child: child);
      if (preview.isVideo) {
        child = Stack(
          alignment: Alignment.center,
          children: [
            child,
            DecoratedBox(
              key: const Key('chatx_link_preview_play'),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(height == null ? 10 : 4),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: height == null ? 28 : 18,
                ),
              ),
            ),
          ],
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      );
    }

    final Widget content = switch (layout) {
      ChatLinkPreviewLayout.compact => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: texts),
            const SizedBox(width: 10),
            picture(64, height: 64),
          ],
        ),
      ChatLinkPreviewLayout.large => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            texts,
            const SizedBox(height: 8),
            picture(maxWidth),
          ],
        ),
      ChatLinkPreviewLayout.textOnly || ChatLinkPreviewLayout.auto => texts,
    };

    final tappable = interactive && uri != null && onLinkTap != null;
    return Semantics(
      link: tappable,
      label: [site, if (preview.title != null) preview.title!].join(', '),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: math.min(240, maxWidth)),
        child: Material(
          key: const Key('chatx_link_preview'),
          color: style.backgroundColor ?? textColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(style.borderRadius ?? 12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tappable ? () => onLinkTap(uri) : null,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 3, color: accentColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                      child: content,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder shown while a preview loads, with a soft shimmer.
class _LinkPreviewSkeleton extends StatefulWidget {
  const _LinkPreviewSkeleton({required this.color, required this.maxWidth});

  final Color color;
  final double maxWidth;

  @override
  State<_LinkPreviewSkeleton> createState() => _LinkPreviewSkeletonState();
}

class _LinkPreviewSkeletonState extends State<_LinkPreviewSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color.withValues(alpha: 0.08);
    final line = widget.color.withValues(alpha: 0.14);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
          widthFactor: widthFactor,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
    return Semantics(
      key: const Key('chatx_link_preview_loading'),
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: math.min(240, widget.maxWidth),
            maxWidth: widget.maxWidth,
          ),
          child: AnimatedBuilder(
            animation: _shimmer,
            builder: (context, child) {
              final t = _shimmer.value;
              return ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment(-1.5 + 3 * t, 0),
                  end: Alignment(-0.5 + 3 * t, 0),
                  colors: [
                    line,
                    widget.color.withValues(alpha: 0.24),
                    line,
                  ],
                ).createShader(rect),
                child: child,
              );
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(13, 10, 10, 12),
              decoration: BoxDecoration(
                color: base,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  bar(0.3, 10),
                  const SizedBox(height: 8),
                  bar(0.85, 12),
                  const SizedBox(height: 6),
                  bar(0.6, 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Preview of the link being typed, above the input, with a close button.
class _ComposerLinkPreview extends StatelessWidget {
  const _ComposerLinkPreview({required this.state});

  final _ChatViewState state;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final theme = ChatThemeData.of(context);
    final textColor = theme.incomingTextStyle.color ??
        Theme.of(context).colorScheme.onSurface;
    return ValueListenableBuilder<_ComposerLinkState?>(
      valueListenable: state._composerLink,
      builder: (context, link, _) {
        final Widget content;
        if (link == null) {
          content = const SizedBox(width: double.infinity);
        } else {
          final preview = link.preview;
          content = Padding(
            key: const Key('chatx_composer_link_preview'),
            padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => preview == null
                        ? _LinkPreviewSkeleton(
                            color: textColor,
                            maxWidth: constraints.maxWidth,
                          )
                        : _LinkPreviewCard(
                            view: state.widget,
                            preview: preview,
                            details: null,
                            textColor: textColor,
                            accent: theme.outgoingBubbleColor,
                            maxWidth: constraints.maxWidth,
                            interactive: false,
                            compactOverride: true,
                          ),
                  ),
                ),
                IconButton(
                  key: const Key('chatx_link_preview_close'),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: state._dismissComposerLink,
                ),
              ],
            ),
          );
        }
        return AnimatedSize(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: content,
        );
      },
    );
  }
}
