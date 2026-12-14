import 'package:material_ui/material_ui.dart';

import 'segment.dart';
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
class MultiSegmentedControl extends StatelessWidget {
  const MultiSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.height,
  }) : assert(segments.length > 0, 'segments must not be empty');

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

  void _toggle(int index) {
    final next = {...selected};
    if (!next.add(index)) next.remove(index);
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SegmentedControlTheme.of(context).copyWith(height: height);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: theme.height,
      padding: theme.trackPadding,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: theme.trackColor,
        shape: theme.resolvedTrackShape,
      ),
      child: Row(
        children: [
          for (var i = 0; i < segments.length; i++)
            Expanded(child: _tile(i, theme, textTheme)),
        ],
      ),
    );
  }

  Widget _tile(int i, SegmentedControlTheme theme, TextTheme textTheme) {
    final segment = segments[i];
    final on = selected.contains(i);
    final active = enabled && segment.enabled && !segment.loading;
    final color = theme.colorFor(selected: on, enabled: active);
    final style = theme.resolvedLabelStyle(
      textTheme,
      selected: on,
      enabled: active,
    );

    return Semantics(
      button: true,
      selected: on,
      focusable: active,
      enabled: active,
      label: segment.semanticLabel ?? segment.label,
      excludeSemantics: true,
      onTap: active ? () => _toggle(i) : null,
      child: FocusableActionDetector(
        enabled: active,
        descendantsAreFocusable: false,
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
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: active ? () => _toggle(i) : null,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: on ? theme.indicatorColor : null,
              shape: theme.resolvedIndicatorShape,
            ),
            child: Padding(
              padding: theme.segmentPadding,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (segment.icon != null) ...[
                      Icon(
                        on
                            ? segment.selectedIcon ?? segment.icon
                            : segment.icon,
                        size: theme.iconSize,
                        color: color,
                      ),
                      SizedBox(width: theme.iconLabelSpacing),
                    ],
                    Flexible(
                      child: Text(
                        segment.label,
                        style: style,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
