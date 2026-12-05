part of '../chat_view.dart';

/// Lets the user drag a bubble toward either side to trigger the action of
/// that side. See [ChatSwipeActions].
///
/// Only [child] moves. The icon of the action follows the edge of the bubble
/// that the drag uncovers, grows with the drag and turns fully opaque past
/// the threshold. Releasing always slides the bubble back; past the
/// threshold it also runs the action.
class _SwipeBubble extends StatefulWidget {
  const _SwipeBubble({
    required this.config,
    required this.onTriggered,
    required this.child,
  });

  final ChatSwipeActions config;

  /// Called with the action whose threshold was passed.
  final ValueChanged<ChatSwipeAction> onTriggered;
  final Widget child;

  @override
  State<_SwipeBubble> createState() => _SwipeBubbleState();
}

class _SwipeBubbleState extends State<_SwipeBubble>
    with SingleTickerProviderStateMixin {
  static const double _iconGap = 10;

  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: widget.config.snapDuration,
  );
  Animation<double>? _snapAnimation;

  /// Logical offset: positive toward the end side, negative toward start.
  final ValueNotifier<double> _offset = ValueNotifier(0);
  bool _armed = false;

  @override
  void initState() {
    super.initState();
    _snap.addListener(() => _offset.value = _snapAnimation?.value ?? 0);
  }

  @override
  void didUpdateWidget(_SwipeBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    _snap.duration = widget.config.snapDuration;
  }

  @override
  void dispose() {
    _snap.dispose();
    _offset.dispose();
    super.dispose();
  }

  double get _direction =>
      Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  ChatSwipeAction? _actionFor(double offset) => offset > 0
      ? widget.config.towardEnd
      : offset < 0
          ? widget.config.towardStart
          : null;

  void _onDragStart(DragStartDetails details) {
    _snap.stop();
    _armed = false;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final config = widget.config;
    var next = _offset.value + (details.primaryDelta ?? 0) * _direction;
    // A side without an action does not move.
    if (config.towardStart == null && next < 0) next = 0;
    if (config.towardEnd == null && next > 0) next = 0;
    next = next.clamp(-config.maxOffset, config.maxOffset);
    _offset.value = next;

    final armed = next.abs() >= config.threshold;
    if (armed && !_armed && config.haptics) HapticFeedback.lightImpact();
    _armed = armed;
  }

  void _onDragEnd(DragEndDetails details) {
    final action = _armed ? _actionFor(_offset.value) : null;
    _armed = false;
    _snapBack();
    if (action != null) widget.onTriggered(action);
  }

  void _snapBack() {
    _snapAnimation = Tween<double>(begin: _offset.value, end: 0).animate(
      CurvedAnimation(parent: _snap, curve: widget.config.snapCurve),
    );
    _snap.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final l10n = ChatLocalizations.of(context);
    final start = config.towardStart;
    final end = config.towardEnd;
    return Semantics(
      customSemanticsActions: {
        if (end != null)
          CustomSemanticsAction(label: end.label ?? l10n.reply): () =>
              widget.onTriggered(end),
        if (start != null)
          CustomSemanticsAction(label: start.label ?? l10n.reply): () =>
              widget.onTriggered(start),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        onHorizontalDragCancel: () {
          _armed = false;
          _snapBack();
        },
        child: ValueListenableBuilder<double>(
          valueListenable: _offset,
          child: widget.child,
          builder: (context, offset, child) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (offset != 0) _icon(context, offset),
                Transform.translate(
                  offset: Offset(offset * _direction, 0),
                  child: child,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _icon(BuildContext context, double offset) {
    final action = _actionFor(offset);
    if (action == null) return const SizedBox.shrink();
    final config = widget.config;
    final distance = offset.abs();
    final progress = (distance / config.threshold).clamp(0.0, 1.0);
    final armed = distance >= config.threshold;
    final color =
        action.color ?? ChatThemeData.of(context).typingIndicatorColor;
    // Keeps the icon next to the uncovered edge while the bubble moves.
    final edge = distance - config.iconSize - _iconGap;
    final icon = ExcludeSemantics(
      child: Center(
        child: Opacity(
          opacity: armed ? 1 : 0.35 + 0.45 * progress,
          child: Transform.scale(
            scale: 0.7 + 0.3 * progress,
            child: Icon(
              action.icon,
              key: const Key('chatx_swipe_icon'),
              size: config.iconSize,
              color: color,
            ),
          ),
        ),
      ),
    );
    return offset > 0
        ? PositionedDirectional(start: edge, top: 0, bottom: 0, child: icon)
        : PositionedDirectional(end: edge, top: 0, bottom: 0, child: icon);
  }
}
