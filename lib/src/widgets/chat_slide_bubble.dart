import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../l10n/chat_localizations.dart';
import '../material.dart';
import '../models/chat_user.dart';
import '../theme/chat_bubble_border.dart';
import '../theme/chat_theme.dart';
import '../utils/display_name.dart';
import 'chat_avatar.dart';
import 'chat_builders.dart';
import 'chat_people.dart';

/// Where a [ChatSlideBubble] shows the avatar of the author.
enum ChatSlideAvatarPlacement {
  /// Beside the bubble, on the last message of a group. This is how the
  /// default bubbles show it.
  outside,

  /// Inside the bubble, next to the author name, on the first message of a
  /// group.
  inside,
}

/// Builds the author name shown inside a [ChatSlideBubble].
///
/// Return any widget: a styled [Text], a name with a badge, or a full custom
/// design.
typedef ChatSlideAuthorBuilder = Widget Function(
  BuildContext context,
  ChatUser author,
  ChatMessageDetails details,
);

/// Builds a widget shown before the time inside a [ChatSlideBubble], for
/// example a "Translate" link. Return `null` to show nothing.
typedef ChatSlideFooterBuilder = Widget? Function(
  BuildContext context,
  ChatMessageDetails details,
);

/// Look of the slide bubble, an optional bubble design.
///
/// Pass it to `ChatView.slideBubble` to use it for every message, or to a
/// standalone [ChatSlideBubble]. Every `null` field falls back to the value
/// of the current [ChatTheme], so the bubbles follow light and dark mode
/// unless you set colors here. The tail is always the one of
/// [ChatTheme.bubbleTail].
///
/// Compared with the default bubbles, the slide bubble shows the author
/// name inside the bubble, can show the avatar there too, accepts gradients
/// and custom shadows, and has a slot before the time. Combine it with
/// `ChatView.swipeActions` for the two-way swipe.
///
/// ```dart
/// ChatView(
///   slideBubble: ChatSlideBubbleStyle(
///     outgoingGradient: const LinearGradient(
///       colors: [Color(0xFFE2725B), Color(0xFFC2410C)],
///     ),
///     incomingColor: const Color(0xFFF1ECE4),
///     authorColors: const [Color(0xFF0F766E), Color(0xFF9333EA)],
///     avatarPlacement: ChatSlideAvatarPlacement.inside,
///   ),
///   // ...
/// )
/// ```
@immutable
class ChatSlideBubbleStyle {
  /// Creates a slide bubble style.
  const ChatSlideBubbleStyle({
    this.outgoingColor,
    this.incomingColor,
    this.outgoingGradient,
    this.incomingGradient,
    this.outgoingTextStyle,
    this.incomingTextStyle,
    this.outgoingBorderSide,
    this.incomingBorderSide,
    this.shadows,
    this.radius,
    this.groupedRadius,
    this.padding,
    this.maxWidth,
    this.maxWidthFactor,
    this.authorBuilder,
    this.authorNameStyle,
    this.authorColors,
    this.avatarPlacement = ChatSlideAvatarPlacement.outside,
    this.insideAvatarSize = 32,
    this.timestampStyle,
    this.statusColor,
    this.readStatusColor,
    this.footerLeadingBuilder,
  });

  /// Background of the current user's bubbles. Defaults to
  /// [ChatTheme.outgoingBubbleColor].
  final Color? outgoingColor;

  /// Background of other users' bubbles. Defaults to
  /// [ChatTheme.incomingBubbleColor].
  final Color? incomingColor;

  /// Gradient of the current user's bubbles. Replaces [outgoingColor].
  final Gradient? outgoingGradient;

  /// Gradient of other users' bubbles. Replaces [incomingColor].
  final Gradient? incomingGradient;

  /// Merged on top of [ChatTheme.outgoingTextStyle].
  final TextStyle? outgoingTextStyle;

  /// Merged on top of [ChatTheme.incomingTextStyle].
  final TextStyle? incomingTextStyle;

  /// Outline of the current user's bubbles. Defaults to
  /// [ChatTheme.outgoingBubbleBorderSide].
  final BorderSide? outgoingBorderSide;

  /// Outline of other users' bubbles. Defaults to
  /// [ChatTheme.incomingBubbleBorderSide].
  final BorderSide? incomingBorderSide;

  /// Shadows of every bubble. When `null`, bubbles use
  /// [ChatTheme.bubbleElevation].
  final List<BoxShadow>? shadows;

  /// Corner radius. Defaults to [ChatTheme.bubbleRadius].
  final double? radius;

  /// Corner radius where consecutive bubbles of a group touch. Defaults to
  /// [ChatTheme.bubbleGroupedRadius].
  final double? groupedRadius;

  /// Padding inside the bubble, not counting the tail. Defaults to
  /// [ChatTheme.bubblePadding].
  final EdgeInsetsGeometry? padding;

  /// Maximum bubble width in logical pixels. Defaults to
  /// [ChatTheme.maxBubbleWidth]. Only `ChatView` uses it.
  final double? maxWidth;

  /// Maximum bubble width as a fraction of the list width. Defaults to
  /// [ChatTheme.maxBubbleWidthFactor]. Only `ChatView` uses it.
  final double? maxWidthFactor;

  /// Replaces the author name inside the bubble. Defaults to the name with
  /// the role badge, styled with [authorNameStyle].
  final ChatSlideAuthorBuilder? authorBuilder;

  /// Merged on top of [ChatTheme.userNameTextStyle] for the default name.
  final TextStyle? authorNameStyle;

  /// Colors for author names. Each author always gets the same color,
  /// picked from their id. When `null`, names use [authorNameStyle].
  final List<Color>? authorColors;

  /// Where the avatar goes. Defaults to [ChatSlideAvatarPlacement.outside].
  final ChatSlideAvatarPlacement avatarPlacement;

  /// Avatar size when [avatarPlacement] is
  /// [ChatSlideAvatarPlacement.inside].
  final double insideAvatarSize;

  /// Merged on top of [ChatTheme.timestampTextStyle].
  final TextStyle? timestampStyle;

  /// Color of the time and of the status icon, except `read` and `failed`.
  /// Defaults to the bubble text color at 72% opacity.
  final Color? statusColor;

  /// Color of the `read` status icon. Defaults to
  /// [ChatTheme.readStatusColor].
  final Color? readStatusColor;

  /// Adds a widget before the time, inside the bubble.
  final ChatSlideFooterBuilder? footerLeadingBuilder;

  /// Background color for one direction. `null` when a gradient is set.
  Color? colorFor(ChatThemeData theme, {required bool isOutgoing}) {
    if (gradientFor(isOutgoing: isOutgoing) != null) return null;
    return (isOutgoing ? outgoingColor : incomingColor) ??
        theme.bubbleColor(isOutgoing: isOutgoing);
  }

  /// Gradient for one direction, if any.
  Gradient? gradientFor({required bool isOutgoing}) =>
      isOutgoing ? outgoingGradient : incomingGradient;

  /// Text style for one direction, merged on top of the theme.
  TextStyle textStyleFor(ChatThemeData theme, {required bool isOutgoing}) =>
      theme
          .bubbleTextStyle(isOutgoing: isOutgoing)
          .merge(isOutgoing ? outgoingTextStyle : incomingTextStyle);

  /// Outline for one direction.
  BorderSide borderSideFor(ChatThemeData theme, {required bool isOutgoing}) =>
      (isOutgoing ? outgoingBorderSide : incomingBorderSide) ??
      theme.bubbleBorderSide(isOutgoing: isOutgoing);

  /// Color of [author]'s name from [authorColors], or `null`.
  Color? authorColorFor(ChatUser author) {
    final colors = authorColors;
    if (colors == null || colors.isEmpty) return null;
    // A stable hash: String.hashCode may differ between platforms.
    var hash = 0;
    for (final unit in author.id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return colors[hash % colors.length];
  }

  /// Returns a copy with the given fields replaced.
  ChatSlideBubbleStyle copyWith({
    Color? outgoingColor,
    Color? incomingColor,
    Gradient? outgoingGradient,
    Gradient? incomingGradient,
    TextStyle? outgoingTextStyle,
    TextStyle? incomingTextStyle,
    BorderSide? outgoingBorderSide,
    BorderSide? incomingBorderSide,
    List<BoxShadow>? shadows,
    double? radius,
    double? groupedRadius,
    EdgeInsetsGeometry? padding,
    double? maxWidth,
    double? maxWidthFactor,
    ChatSlideAuthorBuilder? authorBuilder,
    TextStyle? authorNameStyle,
    List<Color>? authorColors,
    ChatSlideAvatarPlacement? avatarPlacement,
    double? insideAvatarSize,
    TextStyle? timestampStyle,
    Color? statusColor,
    Color? readStatusColor,
    ChatSlideFooterBuilder? footerLeadingBuilder,
  }) {
    return ChatSlideBubbleStyle(
      outgoingColor: outgoingColor ?? this.outgoingColor,
      incomingColor: incomingColor ?? this.incomingColor,
      outgoingGradient: outgoingGradient ?? this.outgoingGradient,
      incomingGradient: incomingGradient ?? this.incomingGradient,
      outgoingTextStyle: outgoingTextStyle ?? this.outgoingTextStyle,
      incomingTextStyle: incomingTextStyle ?? this.incomingTextStyle,
      outgoingBorderSide: outgoingBorderSide ?? this.outgoingBorderSide,
      incomingBorderSide: incomingBorderSide ?? this.incomingBorderSide,
      shadows: shadows ?? this.shadows,
      radius: radius ?? this.radius,
      groupedRadius: groupedRadius ?? this.groupedRadius,
      padding: padding ?? this.padding,
      maxWidth: maxWidth ?? this.maxWidth,
      maxWidthFactor: maxWidthFactor ?? this.maxWidthFactor,
      authorBuilder: authorBuilder ?? this.authorBuilder,
      authorNameStyle: authorNameStyle ?? this.authorNameStyle,
      authorColors: authorColors ?? this.authorColors,
      avatarPlacement: avatarPlacement ?? this.avatarPlacement,
      insideAvatarSize: insideAvatarSize ?? this.insideAvatarSize,
      timestampStyle: timestampStyle ?? this.timestampStyle,
      statusColor: statusColor ?? this.statusColor,
      readStatusColor: readStatusColor ?? this.readStatusColor,
      footerLeadingBuilder: footerLeadingBuilder ?? this.footerLeadingBuilder,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatSlideBubbleStyle &&
          other.outgoingColor == outgoingColor &&
          other.incomingColor == incomingColor &&
          other.outgoingGradient == outgoingGradient &&
          other.incomingGradient == incomingGradient &&
          other.outgoingTextStyle == outgoingTextStyle &&
          other.incomingTextStyle == incomingTextStyle &&
          other.outgoingBorderSide == outgoingBorderSide &&
          other.incomingBorderSide == incomingBorderSide &&
          listEquals(other.shadows, shadows) &&
          other.radius == radius &&
          other.groupedRadius == groupedRadius &&
          other.padding == padding &&
          other.maxWidth == maxWidth &&
          other.maxWidthFactor == maxWidthFactor &&
          other.authorBuilder == authorBuilder &&
          other.authorNameStyle == authorNameStyle &&
          listEquals(other.authorColors, authorColors) &&
          other.avatarPlacement == avatarPlacement &&
          other.insideAvatarSize == insideAvatarSize &&
          other.timestampStyle == timestampStyle &&
          other.statusColor == statusColor &&
          other.readStatusColor == readStatusColor &&
          other.footerLeadingBuilder == footerLeadingBuilder;

  @override
  int get hashCode => Object.hashAll([
        outgoingColor,
        incomingColor,
        outgoingGradient,
        incomingGradient,
        outgoingTextStyle,
        incomingTextStyle,
        outgoingBorderSide,
        incomingBorderSide,
        shadows == null ? null : Object.hashAll(shadows!),
        radius,
        groupedRadius,
        padding,
        maxWidth,
        maxWidthFactor,
        authorBuilder,
        authorNameStyle,
        authorColors == null ? null : Object.hashAll(authorColors!),
        avatarPlacement,
        insideAvatarSize,
        timestampStyle,
        statusColor,
        readStatusColor,
        footerLeadingBuilder,
      ]);
}

/// A standalone slide bubble: author header, content and footer inside the
/// bubble shape of the current [ChatTheme].
///
/// `ChatView` draws it for you when `ChatView.slideBubble` is set. Use this
/// widget directly to build your own message layouts, for example in a
/// `ChatBuilders.bubbleBuilder` or outside a `ChatView`.
///
/// ```dart
/// ChatSlideBubble(
///   details: details,
///   style: const ChatSlideBubbleStyle(incomingColor: Color(0xFFF1ECE4)),
///   footer: const Text('10:42'),
///   child: const Text('See you there!'),
/// )
/// ```
class ChatSlideBubble extends StatelessWidget {
  /// Creates a slide bubble.
  const ChatSlideBubble({
    super.key,
    required this.details,
    required this.child,
    this.style = const ChatSlideBubbleStyle(),
    this.footer,
    this.showAuthor,
    this.onTap,
    this.onLongPress,
  });

  /// The message and its place in its group.
  final ChatMessageDetails details;

  /// The content of the message.
  final Widget child;

  /// The look of the bubble.
  final ChatSlideBubbleStyle style;

  /// Shown at the bottom end, after the leading widget of
  /// [ChatSlideBubbleStyle.footerLeadingBuilder]. Usually the time.
  final Widget? footer;

  /// Whether to show the author header. Defaults to `true` for the first
  /// message of a group by another user.
  final bool? showAuthor;

  /// Called when the bubble is tapped.
  final VoidCallback? onTap;

  /// Called when the bubble is long-pressed.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = ChatThemeData.of(context);
    final outgoing = details.isOutgoing;
    final textStyle = style.textStyleFor(theme, isOutgoing: outgoing);
    final textColor =
        textStyle.color ?? Theme.of(context).colorScheme.onSurface;
    final shape = chatBubbleShape(
      theme: theme,
      details: details,
      radius: style.radius ?? theme.bubbleRadius,
      groupedRadius: style.groupedRadius ?? theme.bubbleGroupedRadius,
      side: style.borderSideFor(theme, isOutgoing: outgoing),
      tail: theme.bubbleTail,
    );
    final direction = Directionality.of(context);
    final padding = (style.padding ?? theme.bubblePadding)
        .resolve(direction)
        .add(shape.contentInsets.resolve(direction));

    final show = showAuthor ?? (!outgoing && details.isFirstInGroup);
    final leading = style.footerLeadingBuilder?.call(context, details);
    final footerColor = style.statusColor ?? textColor.withValues(alpha: 0.72);
    Widget body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        child,
        if (footer != null || leading != null) ...[
          const SizedBox(height: 3),
          DefaultTextStyle.merge(
            style: theme.timestampTextStyle
                .merge(style.timestampStyle)
                .copyWith(color: footerColor),
            child: IconTheme.merge(
              data: IconThemeData(color: footerColor, size: 15),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[leading, const SizedBox(width: 6)],
                  if (footer != null) footer!,
                ],
              ),
            ),
          ),
        ],
      ],
    );
    if (show) {
      body = SlideHeaderLayout(
        header: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: SlideBubbleHeader(
            author: details.message.author,
            details: details,
            style: style,
            showName: true,
            showAvatar:
                style.avatarPlacement == ChatSlideAvatarPlacement.inside,
          ),
        ),
        body: body,
      );
    }

    return SlideBubbleSurface(
      shape: shape,
      color: style.colorFor(theme, isOutgoing: outgoing),
      gradient: style.gradientFor(isOutgoing: outgoing),
      shadows: style.shadows,
      elevation: theme.bubbleElevation,
      shadowColor: theme.bubbleShadowColor,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: padding,
          child: DefaultTextStyle.merge(style: textStyle, child: body),
        ),
      ),
    );
  }
}

/// The bubble shape chatx uses for a message in [details].
///
/// Corners on the author's side tighten inside a group so consecutive
/// bubbles read as one block.
ChatBubbleBorder chatBubbleShape({
  required ChatThemeData theme,
  required ChatMessageDetails details,
  required double radius,
  required double groupedRadius,
  required BorderSide side,
  required ChatBubbleTail tail,
}) {
  final outgoing = details.isOutgoing;
  final round = Radius.circular(radius);
  final tight = Radius.circular(groupedRadius);
  final authorTop = details.isFirstInGroup ? round : tight;
  final authorBottom =
      details.isLastInGroup && tail != ChatBubbleTail.none ? round : tight;
  final borderRadius = outgoing
      ? BorderRadiusDirectional.only(
          topStart: round,
          bottomStart: round,
          topEnd: authorTop,
          bottomEnd: authorBottom,
        )
      : BorderRadiusDirectional.only(
          topStart: authorTop,
          bottomStart: authorBottom,
          topEnd: round,
          bottomEnd: round,
        );
  return ChatBubbleBorder(
    side: side,
    borderRadius: borderRadius,
    tail: tail,
    showTail: switch (tail) {
      ChatBubbleTail.bottom => details.isLastInGroup,
      ChatBubbleTail.top => details.isFirstInGroup,
      ChatBubbleTail.none => false,
    },
    tailAtEnd: outgoing,
    tailWidth: theme.bubbleTailWidth,
    tailHeight: theme.bubbleTailHeight,
  );
}

/// Paints a slide bubble: a solid color or a gradient, optional shadows,
/// and a [Material] for ink effects clipped to [shape].
class SlideBubbleSurface extends StatelessWidget {
  /// Creates a bubble surface.
  const SlideBubbleSurface({
    super.key,
    required this.shape,
    required this.child,
    this.color,
    this.gradient,
    this.shadows,
    this.elevation = 0,
    this.shadowColor,
    this.materialKey,
  });

  /// The bubble shape. Its side is painted as the outline.
  final ChatBubbleBorder shape;

  /// Background color. Ignored when [gradient] is set.
  final Color? color;

  /// Background gradient.
  final Gradient? gradient;

  /// Custom shadows. When `null`, [elevation] applies.
  final List<BoxShadow>? shadows;

  /// Material elevation used when there is no [gradient] and no [shadows].
  final double elevation;

  /// Shadow color for [elevation].
  final Color? shadowColor;

  /// Key of the inner [Material].
  final Key? materialKey;

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (gradient == null && shadows == null) {
      return Material(
        key: materialKey,
        color: color ?? Colors.transparent,
        shape: shape,
        elevation: elevation,
        shadowColor: shadowColor,
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        color: gradient == null ? color : null,
        gradient: gradient,
        shadows: shadows,
      ),
      child: Material(
        key: materialKey,
        type: MaterialType.transparency,
        // The decoration already paints the outline.
        shape: shape.copyWith(side: BorderSide.none),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// The author row at the top of a slide bubble: optional avatar and name.
class SlideBubbleHeader extends StatelessWidget {
  /// Creates an author header.
  const SlideBubbleHeader({
    super.key,
    required this.author,
    required this.details,
    required this.style,
    required this.showName,
    required this.showAvatar,
    this.avatarBuilder,
    this.onAvatarTap,
  });

  /// The author of the message.
  final ChatUser author;

  /// The message and its place in its group.
  final ChatMessageDetails details;

  /// The look of the bubble.
  final ChatSlideBubbleStyle style;

  /// Whether to show the name.
  final bool showName;

  /// Whether to show the avatar.
  final bool showAvatar;

  /// Replaces the default [ChatAvatar].
  final ChatAvatarBuilder? avatarBuilder;

  /// Called when the default avatar is tapped.
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final theme = ChatThemeData.of(context);
    Widget? name;
    if (showName) {
      final builder = style.authorBuilder;
      if (builder != null) {
        name = builder(context, author, details);
      } else {
        var nameStyle = theme.userNameTextStyle.merge(style.authorNameStyle);
        final color = style.authorColorFor(author);
        if (color != null) nameStyle = nameStyle.copyWith(color: color);
        name = ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  author.displayName ?? ChatLocalizations.of(context).someone,
                  key: Key('chatx_slide_author_${details.message.id}'),
                  style: nameStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (author.role case final role?) ...[
                const SizedBox(width: 6),
                ChatRoleBadge(role: role),
              ],
            ],
          ),
        );
      }
    }
    Widget? avatar;
    if (showAvatar) {
      final size = style.insideAvatarSize;
      avatar = SizedBox.square(
        key: Key('chatx_slide_avatar_${details.message.id}'),
        dimension: size,
        child: avatarBuilder?.call(context, author) ??
            ChatAvatar(user: author, size: size, onTap: onAvatarTap),
      );
    }
    if (avatar == null) return name ?? const SizedBox.shrink();
    if (name == null) return avatar;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        const SizedBox(width: 8),
        Flexible(child: name),
      ],
    );
  }
}

/// Lays out a header above a body at the start side, without intrinsic
/// measuring.
///
/// When the header is wider than the body, the body is laid out again at
/// the header's width, so content aligned to the end (like the time) still
/// reaches the end edge of the bubble.
class SlideHeaderLayout extends MultiChildRenderObjectWidget {
  /// Creates the layout.
  SlideHeaderLayout({super.key, required Widget header, required Widget body})
      : super(children: [header, body]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSlideHeaderLayout(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSlideHeaderLayout).textDirection =
        Directionality.of(context);
  }
}

class _SlideHeaderParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSlideHeaderLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SlideHeaderParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SlideHeaderParentData> {
  _RenderSlideHeaderLayout(this._textDirection);

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _header => firstChild!;
  RenderBox get _body => childAfter(firstChild!)!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlideHeaderParentData) {
      child.parentData = _SlideHeaderParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
        _header.getMinIntrinsicWidth(double.infinity),
        _body.getMinIntrinsicWidth(double.infinity),
      );

  @override
  double computeMaxIntrinsicWidth(double height) => math.max(
        _header.getMaxIntrinsicWidth(double.infinity),
        _body.getMaxIntrinsicWidth(double.infinity),
      );

  @override
  double computeMinIntrinsicHeight(double width) =>
      _header.getMinIntrinsicHeight(width) + _body.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _header.getMaxIntrinsicHeight(width) + _body.getMaxIntrinsicHeight(width);

  (Size, Size, double) _measure(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints constraints) layout,
  ) {
    final loose = BoxConstraints(maxWidth: constraints.maxWidth);
    final header = layout(_header, loose);
    var body = layout(_body, constraints.loosen());
    final width = constraints.constrainWidth(
      math.max(header.width, body.width),
    );
    if (body.width < width) {
      body = layout(
        _body,
        BoxConstraints.tightFor(width: width)
            .copyWith(maxHeight: constraints.maxHeight),
      );
    }
    return (header, body, width);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final (header, body, width) = _measure(
      constraints,
      (child, constraints) => child.getDryLayout(constraints),
    );
    return constraints.constrain(Size(width, header.height + body.height));
  }

  @override
  void performLayout() {
    final (header, body, width) = _measure(constraints, (child, constraints) {
      child.layout(constraints, parentUsesSize: true);
      return child.size;
    });
    final headerData = _header.parentData! as _SlideHeaderParentData;
    headerData.offset = Offset(
      _textDirection == TextDirection.rtl ? width - header.width : 0,
      0,
    );
    final bodyData = _body.parentData! as _SlideHeaderParentData;
    bodyData.offset = Offset(0, header.height);
    size = constraints.constrain(Size(width, header.height + body.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
