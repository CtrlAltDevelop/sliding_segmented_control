import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'edge_fade.dart';
import 'segment.dart';
import 'segment_indicator_style.dart';
import 'segment_sizing.dart';
import 'segment_tile.dart';
import 'segmented_control_theme.dart';
import 'segmented_track.dart';

/// The default duration of the indicator slide.
const Duration kSegmentedControlDuration = Duration(milliseconds: 250);

/// Draws a segment's content; see [SlidingSegmentedControl.segmentBuilder].
typedef SegmentBuilder =
    Widget Function(
      BuildContext context,
      int index,
      bool selected,
      Widget child,
    );

/// Draws the indicator; see [SlidingSegmentedControl.indicatorBuilder].
typedef SegmentIndicatorBuilder =
    Widget Function(BuildContext context, double position);

/// A segmented control whose selection is marked by a pill that slides between
/// segments, rather than by a highlighted button.
///
/// By default the segments share the available width equally and the control
/// fills its parent horizontally; [sizing] gives each segment its own width
/// instead, in place or inside a scroll view. Colours, shapes and metrics come
/// from [SegmentedControlTheme]; per-instance overrides on the widget win over
/// it.
///
/// ```dart
/// SlidingSegmentedControl(
///   segments: const [Segment(label: 'Buy'), Segment(label: 'Sell')],
///   selectedIndex: index,
///   onSegmentChanged: (i) => setState(() => index = i),
/// )
/// ```
///
/// The selection can be tapped, dragged — press the pill and slide it, as on
/// iOS — or moved with the arrow keys once the control has focus. The
/// indicator is laid out along the text direction, so the control reads
/// correctly under [TextDirection.rtl] with no extra work.
class SlidingSegmentedControl extends StatefulWidget {
  const SlidingSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onSegmentChanged,
    this.enabled = true,
    this.sizing = SegmentSizing.equal,
    this.axis = Axis.horizontal,
    this.wrapNavigation = false,
    this.onDisabledSegmentTap,
    this.onSegmentLongPress,
    this.indicatorStyle = SegmentIndicatorStyle.pill,
    this.underlineThickness = 2,
    this.enableDrag = true,
    this.enableFeedback = true,
    this.autofocus = false,
    this.scrollController,
    this.duration = kSegmentedControlDuration,
    this.curve = Curves.easeInOut,
    this.height,
    this.padding,
    this.segmentPadding,
    this.trackRadius,
    this.indicatorRadius,
    this.trackShape,
    this.indicatorShape,
    this.labelStyle,
    this.selectedLabelStyle,
    this.trackColor,
    this.indicatorColor,
    this.selectedLabelColor,
    this.unselectedLabelColor,
    this.semanticLabel,
    this.onSegmentReselected,
    this.separatorColor,
    this.indicatorGradient,
    this.spring,
    this.contentLayout = SegmentContentLayout.row,
    this.fadeEdges = false,
    this.confirmSegmentChange,
    this.segmentBuilder,
    this.indicatorBuilder,
    this.onPositionChanged,
    this.scaleHeightWithText = false,
    this.enableNumberShortcuts = false,
  }) : assert(segments.length > 0, 'segments must not be empty'),
       assert(
         selectedIndex >= 0 && selectedIndex < segments.length,
         'selectedIndex must be a valid index into segments',
       );

  /// The segments, laid out in order across the track. Must not be empty.
  final List<Segment> segments;

  /// Index of the selected segment, into [segments].
  final int selectedIndex;

  /// Called with the newly selected index, whether it was tapped, dragged to
  /// or moved to with the keyboard. Not called for the already-selected
  /// segment or for a disabled one.
  final ValueChanged<int> onSegmentChanged;

  /// Whether the whole control accepts input. Disabling it dims every label.
  final bool enabled;

  /// How the segments share the control's width. Equal shares by default.
  final SegmentSizing sizing;

  /// The direction the segments run: [Axis.horizontal] for a row, the
  /// default, or [Axis.vertical] for a column.
  ///
  /// A vertical control shrink-wraps its widest segment unless its width is
  /// constrained, gives every segment at least the theme's `height`, and is
  /// moved with the up and down arrow keys. [sizing] still applies along the
  /// column: `scrollable` needs a bounded height.
  final Axis axis;

  /// Whether the arrow keys wrap from the last enabled segment to the first,
  /// and back, rather than stopping at the ends.
  final bool wrapNavigation;

  /// Called with the index of a disabled segment that was tapped — to explain
  /// why it cannot be picked, say. Not called when the whole control is
  /// [enabled]`: false`.
  final ValueChanged<int>? onDisabledSegmentTap;

  /// Called with the index of an enabled segment that was long-pressed — to
  /// open a context menu, say. A long press does not change the selection.
  final ValueChanged<int>? onSegmentLongPress;

  /// Whether the selection is a filled pill or an underline.
  final SegmentIndicatorStyle indicatorStyle;

  /// Thickness of the line when [indicatorStyle] is
  /// [SegmentIndicatorStyle.underline].
  final double underlineThickness;

  /// Whether the pill can be dragged between segments.
  ///
  /// The drag starts on the pill itself, follows the pointer, and commits to
  /// the segment nearest where it is let go.
  final bool enableDrag;

  /// Whether a selection change fires haptic feedback, which it does as the
  /// pill crosses into a segment mid-drag.
  final bool enableFeedback;

  /// Whether the selected segment takes focus when the control first builds.
  final bool autofocus;

  /// Controller for the scroll view of a [SegmentSizing.scrollable] control.
  /// Ignored by the other sizing modes.
  final ScrollController? scrollController;

  /// How long the indicator takes to slide.
  final Duration duration;

  /// The curve the indicator slides on.
  final Curve curve;

  /// Overrides [SegmentedControlTheme.height].
  final double? height;

  /// Overrides [SegmentedControlTheme.trackPadding].
  final EdgeInsetsGeometry? padding;

  /// Overrides [SegmentedControlTheme.segmentPadding].
  final EdgeInsetsGeometry? segmentPadding;

  /// Overrides [SegmentedControlTheme.trackRadius]. Any
  /// [BorderRadiusGeometry] works, [BorderRadiusDirectional] included.
  final BorderRadiusGeometry? trackRadius;

  /// Overrides [SegmentedControlTheme.indicatorRadius], on the same terms.
  final BorderRadiusGeometry? indicatorRadius;

  /// Overrides [SegmentedControlTheme.trackShape], and with it [trackRadius].
  ///
  /// Any [ShapeBorder] at all, which is how a host brings its own corner
  /// geometry — a `StadiumBorder`, or a squircle from a package such as
  /// `figma_squircle` — without this package depending on it.
  final ShapeBorder? trackShape;

  /// Overrides [SegmentedControlTheme.indicatorShape], and with it
  /// [indicatorRadius]. Any [ShapeBorder], as for [trackShape].
  final ShapeBorder? indicatorShape;

  /// Overrides [SegmentedControlTheme.labelStyle].
  final TextStyle? labelStyle;

  /// Overrides [SegmentedControlTheme.selectedLabelStyle].
  final TextStyle? selectedLabelStyle;

  /// Overrides [SegmentedControlTheme.trackColor].
  final Color? trackColor;

  /// Overrides [SegmentedControlTheme.indicatorColor].
  final Color? indicatorColor;

  /// Overrides [SegmentedControlTheme.selectedLabelColor].
  final Color? selectedLabelColor;

  /// Overrides [SegmentedControlTheme.unselectedLabelColor].
  final Color? unselectedLabelColor;

  /// Screen-reader label for the control as a whole.
  final String? semanticLabel;

  /// Called with the index of the already-selected segment when it is picked
  /// again by a tap or Space / Enter — to scroll a list back to the top, say.
  final ValueChanged<int>? onSegmentReselected;

  /// Overrides [SegmentedControlTheme.separatorColor]: hairlines between the
  /// segments that fade out beside the indicator.
  final Color? separatorColor;

  /// Overrides [SegmentedControlTheme.indicatorGradient].
  final Gradient? indicatorGradient;

  /// Moves the indicator with a spring instead of [duration] and [curve].
  /// Reduced motion still moves it at once.
  final SpringDescription? spring;

  /// Whether each segment's icon sits before its label or above it.
  final SegmentContentLayout contentLayout;

  /// Whether a [SegmentSizing.scrollable] control fades the edges that have
  /// more segments past them.
  final bool fadeEdges;

  /// Asked before the selection moves: return false to keep the current
  /// segment, to guard unsaved changes, say. May return a [Future] — to show a
  /// dialog, say — while which the indicator stays where it is.
  ///
  /// A later pick or drag, or the host changing [selectedIndex] or the number of
  /// [segments], drops a pending answer.
  final FutureOr<bool> Function(int index)? confirmSegmentChange;

  /// Wraps or replaces what each segment draws. `child` is the segment's usual
  /// content, so it can be decorated rather than rebuilt from scratch.
  ///
  /// The segment keeps its padding, semantics and interaction.
  final SegmentBuilder? segmentBuilder;

  /// Draws the indicator in place of the pill or underline. The widget is
  /// sized to the segment it sits under.
  ///
  /// `position` is the continuous index it is at — `0.5` is halfway between
  /// the first two segments — and the builder is called as it moves.
  final SegmentIndicatorBuilder? indicatorBuilder;

  /// Called with the indicator's continuous index as it slides or is dragged,
  /// to keep something else in step with it. A spring may overshoot the ends.
  final ValueChanged<double>? onPositionChanged;

  /// Whether the control grows taller with the platform's text scale, so large
  /// text is not clipped. It never shrinks below [height].
  final bool scaleHeightWithText;

  /// Whether the number keys 1 to 9 select the matching segment while the
  /// control has focus.
  final bool enableNumberShortcuts;

  /// Key on the sliding indicator, so host tests can find and measure it.
  static const Key indicatorKey = Key('sliding_segmented_control.indicator');

  /// Key on the underline drawn by [SegmentIndicatorStyle.underline].
  static const Key underlineKey = Key('sliding_segmented_control.underline');

  /// Key on the segment at [index], so host tests can find and measure it.
  static Key segmentKey(int index) =>
      ValueKey('sliding_segmented_control.segment.$index');

  /// Where the indicator sits along the track's main axis, from `-1` (start)
  /// to `1` (end), for equally-sized segments.
  static double indicatorAlignment(int index, int count) =>
      count < 2 ? 0 : -1 + 2 * index / (count - 1);

  @override
  State<SlidingSegmentedControl> createState() =>
      _SlidingSegmentedControlState();
}

class _SlidingSegmentedControlState extends State<SlidingSegmentedControl>
    with SingleTickerProviderStateMixin {
  /// Where the indicator is, as a continuous index. Animated on a selection
  /// change, and set outright while the pill is being dragged.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  /// Focus nodes and keys, one per segment, grown and shrunk with [segments].
  final List<FocusNode> _nodes = [];
  final List<GlobalKey> _keys = [];

  int? _hovered;
  int? _focused;

  /// The pill's position when the drag began, and the pointer's, so the pill
  /// travels with the pointer rather than jumping under it.
  double? _dragStartPosition;
  double? _dragStartPointer;
  int _dragIndex = 0;

  final GlobalKey _trackKey = GlobalKey();

  RenderSegmentedTrack? get _track =>
      _trackKey.currentContext?.findRenderObject() as RenderSegmentedTrack?;

  bool get _dragging => _dragStartPosition != null;

  /// Bumped by every pick, so that a late [confirmSegmentChange] answer for
  /// an earlier one is dropped.
  int _request = 0;

  double? _reportedPosition;

  @override
  void initState() {
    super.initState();
    _syncSegments();
    _position.addListener(_reportPosition);
  }

  void _reportPosition() {
    if (widget.onPositionChanged == null) return;
    // An instant move happens during build, when the host cannot setState.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _emitPosition());
    } else {
      _emitPosition();
    }
  }

  void _emitPosition() {
    if (!mounted || _position.value == _reportedPosition) return;
    _reportedPosition = _position.value;
    widget.onPositionChanged?.call(_position.value);
  }

  @override
  void didUpdateWidget(SlidingSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSegments();
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.segments.length != oldWidget.segments.length) {
      _request++;
    }
    // The gesture detector goes away with dragging, taking the drag's end and
    // cancel callbacks with it, so a drag in flight has to be dropped here.
    if (_dragging && !(widget.enableDrag && widget.enabled)) {
      _endDrag();
      _animateTo(widget.selectedIndex);
    } else if (widget.selectedIndex != oldWidget.selectedIndex && !_dragging) {
      _animateTo(widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    _position.dispose();
    super.dispose();
  }

  /// Keeps one focus node and one key per segment.
  void _syncSegments() {
    while (_nodes.length < widget.segments.length) {
      _nodes.add(FocusNode(debugLabel: 'Segment ${_nodes.length}'));
      _keys.add(GlobalKey());
    }
    while (_nodes.length > widget.segments.length) {
      _nodes.removeLast().dispose();
      _keys.removeLast();
    }
  }

  /// [SlidingSegmentedControl.duration], or none when the platform asks for
  /// reduced motion.
  Duration get _duration =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : widget.duration;

  void _animateTo(int index) {
    final spring = widget.spring;
    if (spring != null && _duration != Duration.zero) {
      _position.animateWith(
        SpringSimulation(
          spring,
          _position.value,
          index.toDouble(),
          _position.velocity,
          snapToEnd: true,
        ),
      );
      return;
    }
    _position.animateTo(
      index.toDouble(),
      duration: _duration,
      curve: widget.curve,
    );
  }

  bool _selectable(int index) =>
      widget.enabled &&
      widget.segments[index].enabled &&
      !widget.segments[index].loading;

  /// Picks [index], asking [SlidingSegmentedControl.confirmSegmentChange]
  /// first when there is one.
  void _select(int index, {bool feedback = false}) {
    final request = ++_request;
    if (!_selectable(index) || index == widget.selectedIndex) {
      _animateTo(widget.selectedIndex);
      return;
    }
    final answer = widget.confirmSegmentChange?.call(index) ?? true;
    if (answer is Future<bool>) {
      _animateTo(widget.selectedIndex);
      unawaited(_commitWhenConfirmed(answer, request, index, feedback));
    } else if (answer) {
      _commit(index, feedback: feedback);
    } else {
      _animateTo(widget.selectedIndex);
    }
  }

  Future<void> _commitWhenConfirmed(
    Future<bool> answer,
    int request,
    int index,
    bool feedback,
  ) async {
    final confirmed = await answer;
    if (!confirmed || !mounted || request != _request) return;
    if (_selectable(index)) _commit(index, feedback: feedback);
  }

  /// Reports [index] as the new selection, and moves the indicator there.
  ///
  /// The host owns the selection, so the indicator is walked to [index]
  /// optimistically and then corrected once the frame has settled, in case
  /// the host kept the old index.
  void _commit(int index, {required bool feedback}) {
    if (feedback && widget.enableFeedback) HapticFeedback.selectionClick();
    _animateTo(index);
    widget.onSegmentChanged(index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_dragging && widget.selectedIndex != index) {
        _animateTo(widget.selectedIndex);
      }
    });
  }

  /// A tap, or Space / Enter, on the segment at [index].
  void _activate(int index) {
    if (index == widget.selectedIndex && _selectable(index)) {
      widget.onSegmentReselected?.call(index);
    }
    _select(index);
  }

  // --- Dragging ------------------------------------------------------------

  /// [global] along the main axis, in the track's own coordinates.
  double _mainCoordinate(RenderSegmentedTrack track, Offset global) {
    final local = track.globalToLocal(global);
    return widget.axis == Axis.vertical ? local.dy : local.dx;
  }

  void _onDragStart(DragStartDetails details) {
    final track = _track;
    if (track == null || !widget.enableDrag || !widget.enabled) return;
    final x = _mainCoordinate(track, details.globalPosition);
    // Only the pill is draggable; a press anywhere else is a tap.
    if (track.indexForOffset(x) != widget.selectedIndex) return;
    // A drag is a new pick: an answer still awaited must not move the pill
    // from under the finger.
    _request++;
    setState(() {
      _dragStartPosition = _position.value;
      _dragStartPointer = x;
      _dragIndex = widget.selectedIndex;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final track = _track;
    if (track == null || !_dragging) return;
    final x = _mainCoordinate(track, details.globalPosition);
    final centre =
        track.centerForPosition(_dragStartPosition!) + (x - _dragStartPointer!);
    final position = track
        .positionForCenter(centre)
        .clamp(0.0, (widget.segments.length - 1).toDouble());
    _position.value = position;

    final index = position.round();
    if (index != _dragIndex) {
      _dragIndex = index;
      if (widget.enableFeedback && _selectable(index)) {
        HapticFeedback.selectionClick();
      }
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    // Segments may have been removed since the last drag update.
    final index = _position.value.round().clamp(0, widget.segments.length - 1);
    setState(_endDrag);
    _select(index);
  }

  /// A drag the arena took back: settle on the selection the host still holds.
  void _onDragCancel() {
    if (!_dragging) return;
    setState(_endDrag);
    _animateTo(widget.selectedIndex);
  }

  void _endDrag() {
    _dragStartPosition = null;
    _dragStartPointer = null;
  }

  // --- Keyboard ------------------------------------------------------------

  /// Selects the next enabled segment [delta] steps away and moves focus with
  /// it. Stops at the ends, or wraps round when [wrapNavigation] is set.
  void _move(int delta) {
    final rtl =
        widget.axis == Axis.horizontal &&
        Directionality.of(context) == TextDirection.rtl;
    final step = rtl ? -delta : delta;
    final count = widget.segments.length;
    for (var n = 1; n < count; n++) {
      var i = widget.selectedIndex + step * n;
      if (widget.wrapNavigation) {
        i %= count;
      } else if (i < 0 || i >= count) {
        return;
      }
      if (_selectable(i)) {
        _nodes[i].requestFocus();
        _select(i, feedback: true);
        return;
      }
    }
  }

  /// Selects the first enabled segment from the [start] end.
  void _moveToEnd({required bool start}) {
    final indices = List.generate(widget.segments.length, (i) => i);
    for (final i in start ? indices : indices.reversed) {
      if (_selectable(i)) {
        _nodes[i].requestFocus();
        _select(i, feedback: true);
        return;
      }
    }
  }

  /// Selects the segment a number key named, if there is one.
  void _selectNumber(int index) {
    if (index >= widget.segments.length || !_selectable(index)) return;
    _nodes[index].requestFocus();
    _select(index, feedback: true);
  }

  /// The index [_ensureVisible] last scrolled to, so that a rebuild for any
  /// other reason does not fight the reader's own scrolling.
  int? _scrolledTo;

  /// Scrolls the selected segment into view, for a scrollable track.
  void _ensureVisible(int index) {
    if (widget.sizing != SegmentSizing.scrollable || index == _scrolledTo) {
      return;
    }
    final context = _keys[index].currentContext;
    final target = context?.findRenderObject();
    if (context == null || target == null) return;
    _scrolledTo = index;
    // Only this control's own scroll view: `Scrollable.ensureVisible` would
    // scroll every ancestor too, jumping the page to the control.
    Scrollable.of(context).position.ensureVisible(
      target,
      duration: _duration,
      curve: widget.curve,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      alignment: 0.5,
    );
  }

  /// The theme, with this widget's per-instance overrides applied.
  SegmentedControlTheme _theme(BuildContext context) {
    final theme = _overriddenTheme(context);
    if (!widget.scaleHeightWithText) return theme;
    final size = theme.labelStyle?.fontSize ?? 14;
    final factor = MediaQuery.textScalerOf(context).scale(size) / size;
    return theme.copyWith(height: theme.height * math.max(1, factor));
  }

  SegmentedControlTheme _overriddenTheme(BuildContext context) =>
      SegmentedControlTheme.of(context).copyWith(
        height: widget.height,
        trackPadding: widget.padding,
        segmentPadding: widget.segmentPadding,
        trackRadius: widget.trackRadius,
        indicatorRadius: widget.indicatorRadius,
        trackShape: widget.trackShape,
        indicatorShape: widget.indicatorShape,
        labelStyle: widget.labelStyle,
        selectedLabelStyle: widget.selectedLabelStyle,
        trackColor: widget.trackColor,
        indicatorColor: widget.indicatorColor,
        selectedLabelColor: widget.selectedLabelColor,
        unselectedLabelColor: widget.unselectedLabelColor,
        separatorColor: widget.separatorColor,
        indicatorGradient: widget.indicatorGradient,
      );

  /// The indicator colour at a continuous [position], blended between the two
  /// segments it sits between.
  Color _colorAt(SegmentedControlTheme theme, double position) {
    final last = widget.segments.length - 1;
    final clamped = position.clamp(0.0, last.toDouble());
    final low = clamped.floor();
    Color of(int i) =>
        widget.segments[i].indicatorColor ?? theme.indicatorColor;
    return Color.lerp(of(low), of(low < last ? low + 1 : low), clamped - low)!;
  }

  Widget _customIndicator(SegmentIndicatorBuilder builder) => RepaintBoundary(
    child: SizedBox(
      key: SlidingSegmentedControl.indicatorKey,
      child: Builder(builder: (context) => builder(context, _position.value)),
    ),
  );

  Widget _indicator(SegmentedControlTheme theme, Color color) {
    final gradient = theme.indicatorGradient;
    final fill = gradient == null ? color : null;
    return RepaintBoundary(
      child: SizedBox(
        key: SlidingSegmentedControl.indicatorKey,
        child: widget.indicatorStyle == SegmentIndicatorStyle.underline
            ? Align(
                alignment: AlignmentDirectional.bottomStart,
                child: SizedBox(
                  key: SlidingSegmentedControl.underlineKey,
                  width: double.infinity,
                  height: widget.underlineThickness,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: fill, gradient: gradient),
                  ),
                ),
              )
            : DecoratedBox(
                decoration: ShapeDecoration(
                  color: fill,
                  gradient: gradient,
                  shape: theme.resolvedIndicatorShape,
                  shadows: theme.indicatorShadows,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme(context);
    final textTheme = Theme.of(context).textTheme;
    final textDirection = Directionality.of(context);

    if (widget.sizing != SegmentSizing.scrollable) {
      _scrolledTo = null;
    } else if (widget.selectedIndex != _scrolledTo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensureVisible(widget.selectedIndex);
      });
    }

    // Per-segment colours make the indicator change as it slides; without
    // any, one instance is reused for every frame.
    final custom = widget.indicatorBuilder;
    final tinted =
        custom == null && widget.segments.any((s) => s.indicatorColor != null);
    final fixed = custom == null && !tinted
        ? _indicator(theme, theme.indicatorColor)
        : null;
    // Built once here, not on every frame of the slide.
    final flexes = [for (final segment in widget.segments) segment.flex];

    // The control is one tab stop, like a radio group: Tab reaches the
    // selected segment, and the arrow keys move from there.
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].skipTraversal = i != widget.selectedIndex;
    }

    // Each segment is its own layer, so a moving indicator does not repaint
    // them; wrapped here so that a frame of the slide does not rebuild them.
    final segments = [
      for (var i = 0; i < widget.segments.length; i++)
        RepaintBoundary(
          child: SegmentTile(
            key: _keys[i],
            index: i,
            segment: widget.segments[i],
            theme: theme,
            textTheme: textTheme,
            contentLayout: widget.contentLayout,
            focusNode: _nodes[i],
            selected: i == widget.selectedIndex,
            enabled: _selectable(i),
            hovered: _hovered == i,
            focused: _focused == i,
            autofocus: widget.autofocus && i == widget.selectedIndex,
            onHover: (on) {
              if (mounted) setState(() => _hovered = on ? i : null);
            },
            onFocus: (on) {
              if (mounted) setState(() => _focused = on ? i : null);
            },
            axis: widget.axis,
            onTap: () => _activate(i),
            onDisabledTap: widget.enabled && widget.onDisabledSegmentTap != null
                ? () => widget.onDisabledSegmentTap!(i)
                : null,
            onLongPress: widget.onSegmentLongPress == null
                ? null
                : () => widget.onSegmentLongPress!(i),
            onMove: _move,
            onMoveToEnd: _moveToEnd,
            onNumber: widget.enableNumberShortcuts ? _selectNumber : null,
            builder: widget.segmentBuilder,
          ),
        ),
    ];

    Widget track = AnimatedBuilder(
      animation: _position,
      builder: (context, _) => SegmentedTrack(
        key: _trackKey,
        position: _position.value,
        sizing: widget.sizing,
        textDirection: textDirection,
        axis: widget.axis,
        flexes: flexes,
        minSegmentExtent: theme.height,
        separatorColor: theme.separatorColor,
        indicator:
            fixed ??
            (custom != null
                ? _customIndicator(custom)
                : _indicator(theme, _colorAt(theme, _position.value))),
        segments: segments,
      ),
    );

    if (widget.sizing == SegmentSizing.scrollable) {
      track = SingleChildScrollView(
        controller: widget.scrollController,
        scrollDirection: widget.axis,
        physics: const ClampingScrollPhysics(),
        child: track,
      );
      if (widget.fadeEdges) track = EdgeFade(child: track);
    }

    final vertical = widget.axis == Axis.vertical;
    Widget control = Container(
      width: vertical || widget.sizing == SegmentSizing.intrinsic
          ? null
          : double.infinity,
      height: vertical ? null : theme.height,
      padding: theme.trackPadding,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: theme.trackColor,
        shape: theme.resolvedTrackShape,
      ),
      child: track,
    );

    if (widget.enableDrag && widget.enabled) {
      control = GestureDetector(
        // The pill has to track the pointer from where it first touched
        // down, slop included, or it lags the finger by 18 logical pixels.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: vertical ? null : _onDragStart,
        onHorizontalDragUpdate: vertical ? null : _onDragUpdate,
        onHorizontalDragEnd: vertical ? null : _onDragEnd,
        onHorizontalDragCancel: vertical ? null : _onDragCancel,
        onVerticalDragStart: vertical ? _onDragStart : null,
        onVerticalDragUpdate: vertical ? _onDragUpdate : null,
        onVerticalDragEnd: vertical ? _onDragEnd : null,
        onVerticalDragCancel: vertical ? _onDragCancel : null,
        child: control,
      );
    }

    return Semantics(
      label: widget.semanticLabel,
      container: true,
      child: control,
    );
  }
}
