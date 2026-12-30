import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'maintained_page.dart';
import 'segment.dart';
import 'segment_sizing.dart';
import 'segmented_body_transition.dart';
import 'segmented_control_theme.dart';
import 'sliding_segmented_control.dart';

/// The default duration of the body cross-fade.
const Duration kSegmentedBodyDuration = Duration(milliseconds: 200);

/// A [SlidingSegmentedControl] stacked above the body of the selected segment,
/// which cross-fades when the selection changes.
///
/// Works either uncontrolled — it keeps the selection itself, starting at
/// [initialIndex]:
///
/// ```dart
/// SegmentedBody(
///   pages: [
///     SegmentPage.of(label: 'Open', child: OpenPositions()),
///     SegmentPage.of(label: 'Closed', child: ClosedPositions()),
///   ],
/// )
/// ```
///
/// or controlled, by passing [selectedIndex] and updating it from
/// [onSegmentChanged].
///
/// Only the selected page is built, so the others cost nothing until they are
/// picked.
class SegmentedBody extends StatefulWidget {
  const SegmentedBody({
    super.key,
    required this.pages,
    this.selectedIndex,
    this.onSegmentChanged,
    this.initialIndex = 0,
    this.enabled = true,
    this.sizing = SegmentSizing.equal,
    this.enableDrag = true,
    this.enableSwipe = false,
    this.enableFeedback = true,
    this.autofocus = false,
    this.spacing = 14,
    this.controlMargin = EdgeInsets.zero,
    this.controlPadding,
    this.controlHeight,
    this.bodyExpanded = false,
    this.bodyDuration = kSegmentedBodyDuration,
    this.bodyTransition = SegmentedBodyTransition.fade,
    this.transitionBuilder,
    this.indicatorDuration = kSegmentedControlDuration,
    this.indicatorCurve = Curves.easeInOut,
    this.semanticLabel,
    this.maintainState = false,
    this.controller,
    this.controlAtBottom = false,
    this.onSegmentReselected,
    this.onSegmentLongPress,
    this.onDisabledSegmentTap,
  }) : assert(
         controller == null || selectedIndex == null,
         'Give either a controller or a selectedIndex, not both',
       ),
       assert(pages.length > 0, 'pages must not be empty'),
       assert(
         initialIndex >= 0 && initialIndex < pages.length,
         'initialIndex must be a valid index into pages',
       ),
       assert(
         selectedIndex == null ||
             (selectedIndex >= 0 && selectedIndex < pages.length),
         'selectedIndex must be a valid index into pages',
       );

  /// The segments and the body each one shows. Must not be empty.
  final List<SegmentPage> pages;

  /// The selected index. Pass it to drive the selection yourself; leave it
  /// null to let the widget keep its own.
  final int? selectedIndex;

  /// Called with the newly selected index, in both modes.
  final ValueChanged<int>? onSegmentChanged;

  /// The index selected first, when [selectedIndex] is null.
  final int initialIndex;

  /// Whether the control accepts input.
  final bool enabled;

  /// How the control's segments share its width.
  /// See [SlidingSegmentedControl.sizing].
  final SegmentSizing sizing;

  /// Whether the control's pill can be dragged between segments.
  final bool enableDrag;

  /// Whether swiping left or right on the body itself moves to the adjacent
  /// segment, as a [PageView] would. Off by default so it never fights a
  /// horizontally-scrolling body; turn it on for bodies that don't scroll
  /// sideways.
  ///
  /// A swipe that would land on a disabled or loading segment is ignored.
  final bool enableSwipe;

  /// Whether a selection change fires haptic feedback.
  final bool enableFeedback;

  /// Whether the selected segment takes focus when the body first builds.
  final bool autofocus;

  /// Gap between the control and the body.
  final double spacing;

  /// Padding around the control, outside its track.
  final EdgeInsetsGeometry controlMargin;

  /// Padding inside the control's track. Falls back to the theme's
  /// [SegmentedControlTheme.trackPadding].
  final EdgeInsetsGeometry? controlPadding;

  /// Height of the control. Falls back to [SegmentedControlTheme.height].
  final double? controlHeight;

  /// Whether the body fills the remaining height. Leave it false inside a
  /// scroll view, where the height is unbounded.
  final bool bodyExpanded;

  /// How long the body takes to cross-fade.
  final Duration bodyDuration;

  /// Which of the ready-made transitions animates the body. Defaults to a
  /// cross-fade; [SegmentedBodyTransition.slide] follows the direction the
  /// selection moved in.
  ///
  /// Ignored when [transitionBuilder] is set.
  final SegmentedBodyTransition bodyTransition;

  /// A transition of your own, overriding [bodyTransition] when set.
  final AnimatedSwitcherTransitionBuilder? transitionBuilder;

  /// How long the control's indicator takes to slide.
  final Duration indicatorDuration;

  /// The curve the control's indicator slides on.
  final Curve indicatorCurve;

  /// Screen-reader label for the control.
  final String? semanticLabel;

  /// Whether a page keeps its state — scroll offset, text, controllers —
  /// after another is selected. Pages are still built only once first
  /// selected; hidden ones are offstage with their tickers paused.
  ///
  /// Pages are matched by index.
  final bool maintainState;

  /// Holds the selection where the host can reach it: set its value to move to
  /// a segment from anywhere, or listen to it to follow along. Picks are
  /// written back to it. Mutually exclusive with [selectedIndex].
  ///
  /// The host disposes it. [initialIndex] is ignored while it is set.
  final ValueNotifier<int>? controller;

  /// Whether the control sits under the body instead of above it.
  final bool controlAtBottom;

  /// See [SlidingSegmentedControl.onSegmentReselected].
  final ValueChanged<int>? onSegmentReselected;

  /// See [SlidingSegmentedControl.onSegmentLongPress].
  final ValueChanged<int>? onSegmentLongPress;

  /// See [SlidingSegmentedControl.onDisabledSegmentTap].
  final ValueChanged<int>? onDisabledSegmentTap;

  @override
  State<SegmentedBody> createState() => _SegmentedBodyState();
}

class _SegmentedBodyState extends State<SegmentedBody> {
  late int _selectedIndex =
      widget.selectedIndex ?? widget.controller?.value ?? widget.initialIndex;

  /// The index the body last settled on, and which way it moved to get to the
  /// current one: `1` towards the end, `-1` towards the start.
  ///
  /// Held rather than recomputed per build so that an in-flight transition
  /// keeps the direction it started with.
  ///
  /// Seeded eagerly in [initState]: a `late` initialiser would not run until
  /// the first [_recordDirection], by which time the index has already moved
  /// and the direction is lost.
  late int _lastIndex;
  int _direction = 1;

  /// The pages built so far, under [SegmentedBody.maintainState].
  Set<int> _visited = {};

  /// Whether the body has been built once: pages created after that animate in.
  bool _built = false;

  @override
  void initState() {
    super.initState();
    _lastIndex = _effectiveIndex;
    widget.controller?.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  /// The index to show: the host's while controlled, ours otherwise.
  int get _effectiveIndex =>
      (widget.selectedIndex ?? widget.controller?.value ?? _selectedIndex)
          .clamp(0, widget.pages.length - 1);

  void _onControllerChanged() {
    setState(() => _recordDirection(_effectiveIndex));
  }

  @override
  void didUpdateWidget(SegmentedBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
    // Remember what the host shows, so that handing the selection back to
    // this widget does not jump to a stale page.
    final held = oldWidget.selectedIndex ?? oldWidget.controller?.value;
    if (widget.selectedIndex != null || widget.controller != null) {
      _selectedIndex = _effectiveIndex;
    } else if (held != null) {
      _selectedIndex = held;
    }
    // Keep our own index in range when the host swaps a shorter page list in.
    if (_selectedIndex >= widget.pages.length) {
      _selectedIndex = widget.pages.length - 1;
    }
    _recordDirection(_effectiveIndex);
  }

  /// Notes which way the body is travelling, on the way to [index].
  void _recordDirection(int index) {
    if (index == _lastIndex) return;
    _direction = index > _lastIndex ? 1 : -1;
    _lastIndex = index;
  }

  void _onSegmentChanged(int index) {
    final controller = widget.controller;
    if (controller != null) {
      controller.value = index;
    } else if (widget.selectedIndex == null) {
      _recordDirection(index);
      setState(() => _selectedIndex = index);
    }
    widget.onSegmentChanged?.call(index);
  }

  /// Moves [offset] segments over from the current one, skipping the swipe
  /// when that would land outside the pages or on a disabled one.
  void _swipeBy(int offset) {
    final index = _effectiveIndex + offset;
    if (index < 0 || index >= widget.pages.length) return;
    final segment = widget.pages[index].segment;
    if (!segment.enabled || segment.loading) return;
    if (widget.enableFeedback) HapticFeedback.selectionClick();
    _onSegmentChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    final index = _effectiveIndex;
    final currentKey = ValueKey<int>(index);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : widget.bodyDuration;
    final transition =
        widget.transitionBuilder ??
        widget.bodyTransition.builder(
          direction: _direction,
          currentKey: currentKey,
          textDirection: Directionality.of(context),
        );
    _visited = widget.maintainState
        ? {..._visited.where((i) => i < widget.pages.length), index}
        : {};
    Widget body = widget.maintainState
        ? Stack(
            alignment: Alignment.topCenter,
            children: [
              // The selected page last, so that it paints on top.
              for (final i in [..._visited.where((i) => i != index), index])
                MaintainedPage(
                  key: ValueKey<int>(i),
                  active: i == index,
                  animateIn: _built,
                  duration: duration,
                  transitionBuilder: transition,
                  child: KeyedSubtree(
                    key: ValueKey<int>(i),
                    child: widget.pages[i].child,
                  ),
                ),
            ],
          )
        : AnimatedSwitcher(
            duration: duration,
            transitionBuilder: transition,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topCenter,
              children: [...previousChildren, ?currentChild],
            ),
            child: KeyedSubtree(
              key: currentKey,
              child: widget.pages[index].child,
            ),
          );
    _built = true;
    // Keeps the body's repaints apart from the control's sliding pill.
    body = RepaintBoundary(child: body);

    if (widget.enableSwipe && widget.enabled) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      body = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity.abs() < kMinFlingVelocity) return;
          final forward = rtl ? velocity < 0 : velocity > 0;
          _swipeBy(forward ? -1 : 1);
        },
        child: body,
      );
    }

    // Keyed, so that changing [SegmentedBody.controlAtBottom] moves the two
    // rather than rebuilding them and losing page state.
    const bodyKey = ValueKey('body');
    final children = [
      Padding(
        key: const ValueKey('control'),
        padding: widget.controlMargin,
        child: SlidingSegmentedControl(
          segments: [for (final page in widget.pages) page.segment],
          selectedIndex: index,
          onSegmentChanged: _onSegmentChanged,
          enabled: widget.enabled,
          sizing: widget.sizing,
          enableDrag: widget.enableDrag,
          enableFeedback: widget.enableFeedback,
          autofocus: widget.autofocus,
          padding: widget.controlPadding,
          height: widget.controlHeight,
          duration: widget.indicatorDuration,
          curve: widget.indicatorCurve,
          semanticLabel: widget.semanticLabel,
          onSegmentReselected: widget.onSegmentReselected,
          onSegmentLongPress: widget.onSegmentLongPress,
          onDisabledSegmentTap: widget.onDisabledSegmentTap,
        ),
      ),
      if (widget.bodyExpanded)
        Expanded(key: bodyKey, child: body)
      else
        KeyedSubtree(key: bodyKey, child: body),
    ];

    return Column(
      spacing: widget.spacing,
      children: widget.controlAtBottom ? children.reversed.toList() : children,
    );
  }
}
