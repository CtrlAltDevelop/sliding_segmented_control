import 'package:material_ui/material_ui.dart';

import 'segment.dart';
import 'segmented_control_theme.dart';

/// What a segment draws: its child, or icon, label and subtitle, then badge.
///
/// Shared by both controls; not exported.
class SegmentContent extends StatelessWidget {
  const SegmentContent({
    super.key,
    required this.segment,
    required this.theme,
    required this.style,
    required this.color,
    required this.selected,
    this.layout = SegmentContentLayout.row,
  });

  final Segment segment;
  final SegmentedControlTheme theme;
  final TextStyle style;
  final Color color;
  final bool selected;
  final SegmentContentLayout layout;

  @override
  Widget build(BuildContext context) {
    final icon = selected ? segment.selectedIcon ?? segment.icon : segment.icon;
    final stacked = layout == SegmentContentLayout.stacked;
    final gap = stacked
        ? SizedBox(height: theme.iconLabelSpacing)
        : SizedBox(width: theme.iconLabelSpacing);
    Widget content =
        segment.child ??
        Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (segment.loading) ...[
              SizedBox(
                width: theme.iconSize,
                height: theme.iconSize,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              ),
              gap,
            ] else if (icon != null) ...[
              Icon(icon, size: theme.iconSize, color: color),
              gap,
            ] else if (segment.iconWidget != null) ...[
              IconTheme.merge(
                data: IconThemeData(color: color, size: theme.iconSize),
                child: segment.iconWidget!,
              ),
              gap,
            ],
            Flexible(
              child: Text(
                segment.label,
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        );

    if (segment.subtitle != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          content,
          Text(
            segment.subtitle!,
            style: style.copyWith(
              fontSize: (style.fontSize ?? 14) * 0.8,
              fontWeight: FontWeight.normal,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }

    if (segment.badge != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: content),
          SizedBox(width: theme.iconLabelSpacing),
          segment.badge!,
        ],
      );
    }

    return content;
  }
}
