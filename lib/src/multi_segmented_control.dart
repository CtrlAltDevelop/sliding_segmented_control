import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'segment.dart';
import 'segment_content.dart';
import 'segmented_control_theme.dart';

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
  }) : assert(segments.length > 0, 'segments must not be empty'),
       assert(minSelected >= 0, 'minSelected must not be negative'),
       assert(
         maxSelected == null || maxSelected >= minSelected,
         'maxSelected must not be less than minSelected',
       );

  /// The segments, laid out in equal shares of the width.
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
    if (blocked) return;
    if (!next.add(index)) next.remove(index);
    widget.onChanged(next);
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

    return Container(
      height: vertical ? null : theme.height,
      padding: theme.trackPadding,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: theme.trackColor,
        shape: theme.resolvedTrackShape,
      ),
      // Vertical segments are loose flex children: they still share a
      // bounded height equally, and shrink-wrap under an unbounded one.
      child: Flex(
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
      ),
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
          if (focused && _roving != i) setState(() => _roving = i);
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
