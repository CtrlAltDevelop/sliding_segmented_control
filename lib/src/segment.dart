import 'package:flutter/widgets.dart';

/// How a segment arranges its icon and label.
enum SegmentContentLayout {
  /// The icon before the label. The default.
  row,

  /// The icon above the label. Give the control a taller `height` to fit both.
  stacked,
}

/// One segment of a [SlidingSegmentedControl].
///
/// A segment is a [label], an optional leading [icon], and whether it can be
/// picked. Use [Segment.new] for a plain text segment:
///
/// ```dart
/// const Segment(label: 'Open')
/// const Segment(label: 'Closed', icon: Icons.check, enabled: false)
/// ```
///
/// [child] replaces the rendered label and icon with a widget of your own,
/// while [label] stays on as the segment's screen-reader text:
///
/// ```dart
/// Segment(label: 'Open', child: MyPill(count: 3))
/// ```
@immutable
class Segment {
  const Segment({
    required this.label,
    this.icon,
    this.selectedIcon,
    this.iconWidget,
    this.child,
    this.badge,
    this.subtitle,
    this.enabled = true,
    this.loading = false,
    this.flex = 1,
    this.semanticLabel,
    this.tooltip,
    this.selectedColor,
    this.indicatorColor,
  }) : assert(
         icon == null || iconWidget == null,
         'Give a segment either an icon or an iconWidget, not both',
       ),
       assert(flex > 0, 'flex must be positive');

  /// The text shown in the segment.
  ///
  /// Still the segment's screen-reader text when [child] replaces what is
  /// drawn, unless [semanticLabel] overrides it.
  final String label;

  /// An optional icon shown before [label].
  final IconData? icon;

  /// An icon shown instead of [icon] while the segment is selected — an
  /// outlined icon that fills in, say. Falls back to [icon] when null.
  final IconData? selectedIcon;

  /// A widget shown before [label], for icons this package cannot express as
  /// an [IconData] — an avatar, an SVG, a flag. Mutually exclusive with
  /// [icon], and sized by the widget itself rather than by
  /// `SegmentedControlTheme.iconSize`.
  final Widget? iconWidget;

  /// Replaces the icon and label entirely with a widget of your own.
  ///
  /// [label] is still used for semantics, and [badge] is still shown after it.
  final Widget? child;

  /// A widget shown after the label — a count, a dot, a status chip.
  final Widget? badge;

  /// A smaller second line under the label. Give the control a taller
  /// `height` to fit it.
  final String? subtitle;

  /// Whether the segment can be selected. Disabled segments are dimmed and
  /// ignore taps.
  final bool enabled;

  /// Whether the segment is busy. A small spinner replaces its icon and the
  /// segment cannot be picked until it is false again.
  final bool loading;

  /// The share of the width this segment takes under
  /// [SegmentSizing.equal], relative to the other segments' [flex]. With the
  /// default of `1` everywhere the shares are equal; a segment of `2` is twice
  /// as wide as one of `1`. Ignored by the content-sized modes and, in a
  /// vertical control, in favour of the segment's content.
  final double flex;

  /// Screen-reader label. Falls back to [label].
  final String? semanticLabel;

  /// Long-press tooltip. No tooltip is shown when null.
  final String? tooltip;

  /// Label and icon colour while this segment is selected, overriding the
  /// theme's `selectedLabelColor`. A colour set on the label style still wins.
  final Color? selectedColor;

  /// Indicator colour under this segment, overriding the theme's
  /// `indicatorColor`. The indicator blends between colours as it slides.
  /// An indicator gradient, when set, takes precedence.
  final Color? indicatorColor;

  /// A copy of this segment with the given fields replaced.
  Segment copyWith({
    String? label,
    IconData? icon,
    IconData? selectedIcon,
    Widget? iconWidget,
    Widget? child,
    Widget? badge,
    String? subtitle,
    bool? enabled,
    bool? loading,
    double? flex,
    String? semanticLabel,
    String? tooltip,
    Color? selectedColor,
    Color? indicatorColor,
  }) => Segment(
    label: label ?? this.label,
    icon: icon ?? this.icon,
    selectedIcon: selectedIcon ?? this.selectedIcon,
    iconWidget: iconWidget ?? this.iconWidget,
    child: child ?? this.child,
    badge: badge ?? this.badge,
    subtitle: subtitle ?? this.subtitle,
    enabled: enabled ?? this.enabled,
    loading: loading ?? this.loading,
    flex: flex ?? this.flex,
    semanticLabel: semanticLabel ?? this.semanticLabel,
    tooltip: tooltip ?? this.tooltip,
    selectedColor: selectedColor ?? this.selectedColor,
    indicatorColor: indicatorColor ?? this.indicatorColor,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Segment &&
          other.label == label &&
          other.icon == icon &&
          other.selectedIcon == selectedIcon &&
          other.flex == flex &&
          other.iconWidget == iconWidget &&
          other.child == child &&
          other.badge == badge &&
          other.subtitle == subtitle &&
          other.enabled == enabled &&
          other.loading == loading &&
          other.semanticLabel == semanticLabel &&
          other.tooltip == tooltip &&
          other.selectedColor == selectedColor &&
          other.indicatorColor == indicatorColor;

  @override
  int get hashCode => Object.hash(
    label,
    icon,
    selectedIcon,
    flex,
    iconWidget,
    child,
    badge,
    subtitle,
    enabled,
    loading,
    semanticLabel,
    tooltip,
    selectedColor,
    indicatorColor,
  );

  @override
  String toString() => 'Segment($label${enabled ? '' : ', disabled'})';
}

/// A [Segment] paired with the body shown while it is selected, for
/// [SegmentedBody].
@immutable
class SegmentPage {
  const SegmentPage({required this.segment, required this.child});

  /// Convenience constructor that builds the [segment] inline.
  SegmentPage.of({
    required String label,
    required this.child,
    IconData? icon,
    IconData? selectedIcon,
    Widget? iconWidget,
    Widget? badge,
    String? subtitle,
    bool enabled = true,
    bool loading = false,
    double flex = 1,
    String? semanticLabel,
    String? tooltip,
    Color? selectedColor,
    Color? indicatorColor,
  }) : segment = Segment(
         label: label,
         icon: icon,
         selectedIcon: selectedIcon,
         flex: flex,
         iconWidget: iconWidget,
         badge: badge,
         subtitle: subtitle,
         enabled: enabled,
         loading: loading,
         semanticLabel: semanticLabel,
         tooltip: tooltip,
         selectedColor: selectedColor,
         indicatorColor: indicatorColor,
       );

  /// The segment in the control.
  final Segment segment;

  /// The body shown while [segment] is selected.
  final Widget child;

  /// A copy of this page with the given fields replaced.
  SegmentPage copyWith({Segment? segment, Widget? child}) =>
      SegmentPage(segment: segment ?? this.segment, child: child ?? this.child);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SegmentPage && other.segment == segment && other.child == child;

  @override
  int get hashCode => Object.hash(segment, child);

  @override
  String toString() => 'SegmentPage(${segment.label})';
}
