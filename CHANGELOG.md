# Changelog

## 1.7.0 - 2026-12-30

All additions are opt-in; defaults keep the previous behaviour.

- **`confirmSegmentChange`** vetoes a selection change, synchronously or after a
  `Future`.
- **`segmentBuilder`** wraps or replaces what each segment draws.
- **`indicatorBuilder`** draws a custom indicator.
- **`onPositionChanged`** reports the indicator's continuous position.
- **`scaleHeightWithText`** grows the control with the text scale.
- **`enableNumberShortcuts`** selects segments with the keys 1 to 9.
- **`MultiSegmentedControl.sizing`**: `intrinsic` and `scrollable` segments.
- **`MultiSegmentedControl.onSelectionBlocked`** reports a toggle ignored
  because of `minSelected` or `maxSelected`.
- **`MultiSegmentedFormField`**, the multi-select control as a `Form` field.
- **`SegmentedBody.controller`** holds the selection in a `ValueNotifier<int>`.
- **`SegmentedBody.controlAtBottom`** puts the control under the body.
- **`SegmentedBody`** forwards `onSegmentReselected`, `onSegmentLongPress` and
  `onDisabledSegmentTap`.
- **Performance.** Minor: a frame of the indicator's slide no longer creates new
  repaint boundary widgets for the segments.
- **Fixed.** On the web, Enter now selects or toggles the focused segment.
- **Fixed.** A `scrollable` control no longer scrolls the page around it to
  bring itself into view.
- **Fixed.** A `scrollable` control scrolls to the selection again after
  `sizing` was changed away and back.
- **Fixed.** Removing segments during a drag no longer throws a `RangeError`.
- **Fixed.** `MultiSegmentedControl` shows `Segment.tooltip`.
- **Fixed.** Out-of-range indices in `MultiSegmentedControl.selected` no longer
  count towards `maxSelected`, and are left out of the next selection.
- **Fixed.** Screen readers announce `Segment.subtitle`.
- **Fixed.** A `SegmentedBody` that stops being given a `selectedIndex` keeps
  the page it was showing.

## 1.6.1

No change to the package's API or behaviour.

- Search engines: canonical URL, clearer title, description and introduction on the published web page.
- CI: updated the GitHub Actions versions used by the workflows.

## 1.6.0

- **`SegmentedFormField`.** The control as a `Form` field.
- **`onSegmentReselected`.** Called when the selected segment is picked again.
- **Separators.** `separatorColor` draws hairlines that fade beside the
  indicator.
- **`indicatorGradient`** and **`spring`** options for the indicator.
- **Stacked content.** `contentLayout: SegmentContentLayout.stacked` puts the
  icon above the label.
- **Per-segment colours.** `Segment.selectedColor` and
  `Segment.indicatorColor`.
- **`SegmentedBody.maintainState`** keeps visited pages' state.
- **`MultiSegmentedControl.minSelected` / `maxSelected`.**
- **`fadeEdges`** for scrollable controls.
- **Performance.** A sliding indicator no longer repaints the segments, and
  moving between equally sized ones no longer relays it out.
- **Fixed.** Hover and focus no longer recreate stateful segment content.
- **Fixed.** `MultiSegmentedControl` shows hover and focus highlights.
- **Fixed, behaviour change.** `MultiSegmentedControl` now draws
  `Segment.child`, `badge`, `subtitle`, `iconWidget` and `loading`, which it
  ignored before.
- **Fixed.** A vertical `MultiSegmentedControl` lays out under an unbounded
  height, each segment at least the theme's `height`.
- **Fixed.** Swiping a `SegmentedBody` no longer selects a loading segment.

## 1.5.0

- **Vertical mode.** `axis: Axis.vertical` stacks the segments in a column.
  The pill slides and drags vertically, Up/Down move the selection (not
  mirrored under RTL), and `sizing` applies along the column.
- **`Segment.flex`.** Under `SegmentSizing.equal`, segments share the width in
  proportion to their `flex` instead of strictly equally.
- **`Segment.selectedIcon`.** An icon shown in place of `icon` while the
  segment is selected.
- **`onDisabledSegmentTap`.** Called with the index of a disabled segment that
  was tapped, to explain why it cannot be picked.
- **`wrapNavigation`.** Arrow keys wrap from the last enabled segment to the
  first, and back, instead of stopping at the ends.
- **Performance.** Segment measurements are cached: sliding the pill no longer
  re-measures and re-lays out every segment on each animation frame, only the
  indicator is moved. Segments are measured again only when constraints,
  content or configuration change.
- **Loading state.** `Segment.loading` shows a loading indicator in place of
  the segment's content while an action is pending.
- **Subtitle.** `Segment.subtitle` adds a secondary line under the label.
- **`onSegmentLongPress`.** Called with the index of a segment that was long
  pressed.
- **Underline style.** `SegmentIndicatorStyle.underline` is an alternative to
  the pill, with `underlineThickness`.
- **`MultiSegmentedControl`.** A multi-selection segmented control: each
  segment toggles on its own, with selected/enabled semantics and keyboard
  toggling.
- **`MultiSegmentedControl` arrow keys.** Roving focus: one tab stop, arrow
  keys move between enabled segments (RTL-aware), with `axis` and
  `wrapNavigation`.
- All additions are backward compatible; defaults keep the previous behaviour.

## 1.4.1

- Licensed under BSD-3-Clause. Requires a newer Dart SDK and Flutter; dependencies upgraded. No change to the public API.

## 1.4.0

- **Reduced motion.** When the platform asks for it
  (`MediaQuery.disableAnimations`), the indicator slide, the scroll-into-view
  and the body transition all complete instantly instead of animating.
- **Performance.** `SegmentedBody` paints its body in its own repaint
  boundary, so the sliding pill no longer forces the body to repaint, and a
  body transition no longer repaints the control.
- The example is published as a live demo on GitHub Pages:
  https://ctrlaltdevelop.github.io/sliding_segmented_control/

## 1.3.0

- **`SegmentedBody.enableSwipe`** moves to the adjacent segment on a
  horizontal swipe over the body, like a `PageView`. Off by default so it
  never fights a horizontally-scrolling body; a swipe past the first or last
  segment, or onto a disabled one, is ignored.
- `SegmentedControlTheme.fromScheme` — the palette used when no theme is
  registered — now lifts the indicator off the track with a subtle shadow,
  instead of leaving it flat.

## 1.2.0

- No change to the published code. CI moved to the shared reusable workflow in
  CtrlAltDevelop/ci-workflows: formatting, `analyze --fatal-infos`, the tests,
  the example, a changelog entry per version, and a pana score with no points
  lost — the same gate across every package here.
- `material_ui` is bounded at the next major (`>=1.0.0 <2.0.0`) rather than at
  `<3.0.0`, which promised compatibility with a major that does not exist yet.
- Dependency bounds are explicit ranges rather than carets — a floor that
  resolves on the supported SDK, the next major as the ceiling — so a consumer
  already on an older version in the same major is not forced to move.
- The README carries the pub, pub points, CI and licence badges the other
  packages here carry.

## 1.1.0

- The selection can be **dragged**: press the pill and slide it, as on iOS.
  The pill follows the pointer, ticks out haptic feedback as it crosses into
  each segment, and commits to the segment nearest where it is let go. A press
  that starts anywhere but on the pill is still an ordinary tap. `enableDrag`
  and `enableFeedback` turn each half of that off.
- **Keyboard support.** The control is one tab stop, like a radio group: Tab
  reaches the selected segment, the arrow keys move the selection from there —
  stepping over disabled segments, stopping at the ends, and mirroring under
  RTL — Home and End jump to either end, and Space or Enter selects the
  focused segment. `autofocus` gives the control focus on first build.
- The focused segment is drawn with `focusColor` behind it and a ring in
  `focusOutlineColor`, and the segment under the pointer takes `hoverColor`.
  All three are on the theme, alongside `focusOutlineWidth`.
- **Sizing modes**, through `sizing`. `SegmentSizing.equal` is the old
  behaviour and stays the default; `intrinsic` sizes each segment to its own
  content and shrink-wraps the control, squeezing the segments proportionally
  rather than overflowing when they do not fit; `scrollable` puts
  content-sized segments in a horizontal scroll view that keeps the selection
  in view. The pill takes the width of whichever segment it is under.
- `SegmentedControlTheme.segmentPadding` insets a segment's content, and is
  what gives a content-sized segment its width beyond the label.
- `Segment` gains `iconWidget` for an icon this package cannot express as an
  `IconData`, `badge` for a count or status chip after the label, and `child`
  to replace the icon and label outright while `label` stays on as the
  screen-reader text. `Segment` and `SegmentPage` both gain `copyWith`, and
  `SegmentPage` now compares by value.
- Every segment carries `SlidingSegmentedControl.segmentKey(index)`, so host
  tests can find and measure one.
- The floors come down to Dart 3.12.0 and Flutter 3.44.0, which is as low as
  `material_ui` itself goes — nothing here needs anything newer than
  `RoundedSuperellipseBorder`, in the framework since 3.32. The example moves
  down with the package.
- The `material_ui` constraint floats across major versions,
  `>=1.0.0 <3.0.0`, rather than being capped at 1.x.
- The layout is a render object rather than a `Stack` of aligned children,
  which is what lets the pill size itself to segments of different widths.
  Nothing public changed with it: `indicatorKey` and `indicatorAlignment` are
  where they were, and the widget is drop-in from 1.0.0.

## 1.0.0

- **Breaking.** Material comes from the `material_ui` package, not from
  `package:flutter/material.dart`. Every `import 'package:flutter/material.dart'`
  is now `import 'package:material_ui/material_ui.dart'`.

  The types this package exposes — `ThemeExtension`, `ThemeData`,
  `ColorScheme`, `TextTheme` — are `material_ui`'s, and those are distinct
  from the framework's classes of the same name. A host registering
  `SegmentedControlTheme` as a theme extension, or reading it through
  `SegmentedControlTheme.of`, has to be on `material_ui` too. `dart fix
  --apply --code=migrate_design_widgets` does the import rewrite for you.

  Hosts still on framework Material stay on 0.1.1.
- The SDK floor moves to Dart 3.13.0 and Flutter 3.47.0.
- The example's Flutter floor, left behind at 3.27.0, moves up with the
  package.

## 0.1.1

- Dropped the `figma_squircle` dependency: the package now needs nothing but
  Flutter. Corners are drawn by `RoundedSuperellipseBorder`, in the framework
  since Flutter 3.32, which the engine rasterises directly.
- Corner radii are settable from the call site. `trackRadius` and
  `indicatorRadius` take any `BorderRadiusGeometry` — one radius, a different
  radius per corner, elliptical corners, or the directional
  `BorderRadiusDirectional` — on the theme or per instance.
- `trackShape` / `indicatorShape` take a whole `ShapeBorder`, also per
  instance, so a host can bring corner geometry this package does not ship —
  a `figma_squircle` squircle, for instance — and keep that dependency in its
  own pubspec.
- `cornerSmoothing`, a `figma_squircle` notion, gives way to the
  `smoothCorners` flag.
- The Flutter floor moves to 3.32.0 for `RoundedSuperellipseBorder`.

## 0.1.0

- First release.
- `SlidingSegmentedControl` — a segmented control whose selection is marked by
  a pill sliding between equally-sized segments, with per-segment icons,
  tooltips and disabled states.
- `SegmentedBody` — the control above the body of the selected segment, which
  cross-fades on change. Works controlled or uncontrolled, and builds only the
  selected page.
- `SegmentedBodyTransition` — `fade` (the default), `slide` and `scale` for the
  body change, with `transitionBuilder` still there for anything else. `slide`
  follows the direction the selection moved in, and mirrors under RTL.
- `SegmentedControlTheme`, a `ThemeExtension` covering colours, text styles,
  shapes and metrics, with `copyWith` and `lerp`. With none registered, the
  palette is derived from the ambient `ColorScheme`.
- Right-to-left is handled by positioning the indicator with
  `AlignmentDirectional`.
- Segments are exposed to screen readers as buttons carrying their selected and
  enabled state.
- README screenshots are generated from the real widgets by
  `example/test/screenshots_test.dart`.
