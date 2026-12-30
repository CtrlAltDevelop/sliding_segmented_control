import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'segment.dart';
import 'segment_content.dart';
import 'segment_sizing.dart';
import 'segmented_control_theme.dart';
import 'segmented_track.dart';

/// A segmented control where any number of segments can be on at once.
///
/// Unlike [SlidingSegmentedControl] there is no sliding pill: each selected
/// segment is filled on its own, and tapping toggles it. The host owns the
/// selection, and receives a new set on every change.
///
/// ```dart
/// MultiSegmentedControl(
///   segments: const [Segment(label: 'Bold'), Segment(label: 'Italic')],
///   selected: styles,
///   onChanged: (next) => setState(() => styles = next),
/// )
/// ```
///
/// Looks come from [SegmentedControlTheme], like the single-select control.
///
/// The control is one tab stop, like [SlidingSegmentedControl]: Tab reaches the
/// last focused segment, and the arrow keys move focus (without toggling) to
/// the next enabled one. Space / Enter toggles the focused segment.
class MultiSegmentedControl extends StatefulWidget {
  const MultiSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.height,
    this.axis = Axis.horizontal,
    this.wrapNavigation = false,
    this.minSelected = 0,
    this.maxSelected,
    this.sizing = SegmentSizing.equal,
    this.onSelectionBlocked,
  }) : assert(segments.length > 0, 'segments must not be empty'),
       assert(minSelected >= 0, 'minSelected must not be negative'),
       assert(
         maxSelected == null || maxSelected >= minSelected,
         'maxSelected must not be less than minSelected',
       );

  /// The segments, sharing the width as [sizing] says.
  final List<Segment> segments;

  /// Indices of the segments that are on.
  final Set<int> selected;

  /// Called with the new selection, a fresh set, after a segment is toggled.
  final ValueChanged<Set<int>> onChanged;

  /// Whether the whole control accepts input.
  final bool enabled;

  /// Overrides [SegmentedControlTheme.height].
  final double? height;

  /// [Axis.vertical] stacks the segments in a column and moves focus with the
  /// up and down arrow keys instead of left and right. [height] is ignored.
  final Axis axis;

  /// Whether the arrow keys wrap from the last enabled segment to the first,
  /// and back.
  final bool wrapNavigation;

  /// The fewest segments that can be on: a toggle that would turn one off
  /// below this is ignored.
  final int minSelected;

  /// The most segments that can be on: a toggle that would turn one on beyond
  /// this is ignored. Null means no limit.
  final int? maxSelected;

  /// How the segments share the control's width, as for
  /// [SlidingSegmentedControl.sizing]. Equal shares by default.
  final SegmentSizing sizing;

  /// Called with the index of a segment whose toggle was ignored because of
  /// [minSelected] or [maxSelected], to say why.
  final ValueChanged<int>? onSelectionBlocked;

  @override
  State<MultiSegmentedControl> createState() => _MultiSegmentedControlState();
}

class _MoveFocusIntent extends Intent {
  const _MoveFocusIntent(this.delta);
  final int delta;
}

class _MultiSegmentedControlState extends State<MultiSegmentedControl> {
  final List<FocusNode> _nodes = [];

  /// The segment that holds the control's single tab stop.
  int _roving = 0;

  int? _hovered;
  int? _focused;

  static const _horizontalShortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveFocusIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowRight): _MoveFocusIntent(1),
  };

  static const _verticalShortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowUp): _MoveFocusIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowDown): _MoveFocusIntent(1),
  };

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  bool _active(int i) =>
      widget.enabled &&
      widget.segments[i].enabled &&
      !widget.segments[i].loading;

  /// Keeps one focus node per segment.
  void _syncNodes() {
    while (_nodes.length < widget.segments.length) {
      _nodes.add(FocusNode(debugLabel: 'Segment ${_nodes.length}'));
    }
    while (_nodes.length > widget.segments.length) {
      _nodes.removeLast().dispose();
    }
  }

  /// [_roving] if it can still take focus, else the first segment that can.
  int get _tabStop {
    if (_roving < widget.segments.length && _active(_roving)) return _roving;
    return List.generate(
      widget.segments.length,
      (i) => i,
    ).firstWhere(_active, orElse: () => 0);
  }

  void _toggle(int index) {
    // Indices left over from a longer list of segments do not count.
    final next = {
      for (final i in widget.selected)
        if (i >= 0 && i < widget.segments.length) i,
    };
    final count = next.length;
    final max = widget.maxSelected;
    final blocked = widget.selected.contains(index)
        ? count <= widget.minSelected
        : max != null && count >= max;
    if (blocked) {
      widget.onSelectionBlocked?.call(index);
      return;
    }
    if (!next.add(index)) next.remove(index);
    widget.onChanged(next);
  }

  /// Scrolls a scrollable track to the segment that took focus. Only its own
  /// scroll view moves, not the page around it.
  void _showFocused(int index) {
    final context = _nodes[index].context;
    final target = context?.findRenderObject();
    if (context == null || target == null) return;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Scrollable.of(context).position.ensureVisible(
      target,
      alignment: 0.5,
      duration: still ? Duration.zero : const Duration(milliseconds: 250),
    );
  }

  /// Moves focus to the next enabled segment [delta] steps away.
  void _move(int from, int delta) {
    final rtl =
        widget.axis == Axis.horizontal &&
        Directionality.of(context) == TextDirection.rtl;
    final step = rtl ? -delta : delta;
    final count = widget.segments.length;
    for (var n = 1; n < count; n++) {
      var i = from + step * n;
      if (widget.wrapNavigation) {
        i %= count;
      } else if (i < 0 || i >= count) {
        return;
      }
      if (_active(i)) {
        _nodes[i].requestFocus();
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncNodes();
    final tabStop = _tabStop;
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].skipTraversal = i != tabStop;
    }
    final vertical = widget.axis == Axis.vertical;
    final theme = SegmentedControlTheme.of(
      context,
    ).copyWith(height: widget.height);
    final textTheme = Theme.of(context).textTheme;

    Widget content;
    if (widget.sizing == SegmentSizing.equal) {
      // Vertical segments are loose flex children: they still share a
      // bounded height equally, and shrink-wrap under an unbounded one.
      content = Flex(
        direction: widget.axis,
        mainAxisSize: vertical ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (var i = 0; i < widget.segments.length; i++)
            Flexible(
              fit: vertical ? FlexFit.loose : FlexFit.tight,
              child: vertical
                  ? ConstrainedBox(
                      constraints: BoxConstraints(minHeight: theme.height),
                      child: _tile(i, theme, textTheme),
                    )
                  : _tile(i, theme, textTheme),
            ),
        ],
      );
    } else {
      // The sliding control's track sizes by content; it has no pill here.
      content = SegmentedTrack(
        position: 0,
        sizing: widget.sizing,
        textDirection: Directionality.of(context),
        axis: widget.axis,
        minSegmentExtent: theme.height,
        indicator: const SizedBox.shrink(),
        segments: [
          for (var i = 0; i < widget.segments.length; i++)
            _tile(i, theme, textTheme),
        ],
      );
      if (widget.sizing == SegmentSizing.scrollable) {
        content = SingleChildScrollView(
          scrollDirection: widget.axis,
          physics: const ClampingScrollPhysics(),
          child: content,
        );
      }
    }

    return Container(
      height: vertical ? null : theme.height,
      padding: theme.trackPadding,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: theme.trackColor,
        shape: theme.resolvedTrackShape,
      ),
      child: content,
    );
  }

  Widget _tile(int i, SegmentedControlTheme theme, TextTheme textTheme) {
    final segment = widget.segments[i];
    final on = widget.selected.contains(i);
    final active = _active(i);
    final palette = theme.copyWith(selectedLabelColor: segment.selectedColor);
    final color = palette.colorFor(selected: on, enabled: active);
    final style = palette.resolvedLabelStyle(
      textTheme,
      selected: on,
      enabled: active,
    );

    Widget tile = Semantics(
      button: true,
      selected: on,
      focusable: active,
      enabled: active,
      label: segment.semanticLabel ?? segment.label,
      hint: segment.semanticLabel == null ? segment.subtitle : null,
      excludeSemantics: true,
      onTap: active ? () => _toggle(i) : null,
      child: FocusableActionDetector(
        enabled: active,
        focusNode: _nodes[i],
        descendantsAreFocusable: false,
        onShowHoverHighlight: (on) {
          if (mounted) setState(() => _hovered = on ? i : null);
        },
        onShowFocusHighlight: (on) {
          if (mounted) setState(() => _focused = on ? i : null);
        },
        onFocusChange: (focused) {
          if (!focused) return;
          if (widget.sizing == SegmentSizing.scrollable) _showFocused(i);
          if (_roving != i) setState(() => _roving = i);
        },
        shortcuts: widget.axis == Axis.vertical
            ? _verticalShortcuts
            : _horizontalShortcuts,
        mouseCursor: active
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle(i);
              return null;
            },
          ),
          // What Enter sends on the web.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              _toggle(i);
              return null;
            },
          ),
          _MoveFocusIntent: CallbackAction<_MoveFocusIntent>(
            onInvoke: (intent) {
              _move(i, intent.delta);
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: active ? () => _toggle(i) : null,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: on ? segment.indicatorColor ?? theme.indicatorColor : null,
              shape: theme.resolvedIndicatorShape,
            ),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: theme.overlayFor(
                  hovered: active && _hovered == i,
                  focused: _focused == i,
                ),
                shape: _focused == i && theme.focusOutlineWidth > 0
                    ? theme.resolvedFocusOutlineShape
                    : theme.resolvedIndicatorShape,
              ),
              child: Padding(
                padding: theme.segmentPadding,
                child: Center(
                  // A content-sized segment shrinks to what it draws.
                  widthFactor: widget.sizing == SegmentSizing.equal ? null : 1,
                  child: SegmentContent(
                    segment: segment,
                    theme: theme,
                    style: style,
                    color: color,
                    selected: on,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (segment.tooltip != null) {
      tile = Tooltip(message: segment.tooltip!, child: tile);
    }
    return tile;
  }
}
