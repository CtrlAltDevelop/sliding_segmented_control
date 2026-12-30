# sliding_segmented_control

<p align="center">
  <a href="https://ctrlaltdev.me/sliding_segmented_control/">
    <img src="https://img.shields.io/badge/%E2%96%B6_LIVE_DEMO-Try_it_in_your_browser-0175C2?style=for-the-badge&logo=flutter&logoColor=white&labelColor=0F172A" alt="Live demo: try it in your browser" height="44">
  </a>
</p>

[![pub package](https://img.shields.io/pub/v/sliding_segmented_control.svg)](https://pub.dev/packages/sliding_segmented_control)
[![pub points](https://img.shields.io/pub/points/sliding_segmented_control)](https://pub.dev/packages/sliding_segmented_control/score)
[![pub likes](https://img.shields.io/pub/likes/sliding_segmented_control)](https://pub.dev/packages/sliding_segmented_control/score)
[![CI](https://github.com/CtrlAltDevelop/sliding_segmented_control/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/CtrlAltDevelop/sliding_segmented_control/actions/workflows/ci.yml?query=branch%3Amain)
[![license: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/CtrlAltDevelop/sliding_segmented_control/blob/main/LICENSE)
[![live demo](https://img.shields.io/badge/demo-live-brightgreen)](https://ctrlaltdev.me/sliding_segmented_control/)
[![Dart](https://img.shields.io/badge/Dart-%5E3.12-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A53.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![last commit](https://img.shields.io/github/last-commit/CtrlAltDevelop/sliding_segmented_control/main)](https://github.com/CtrlAltDevelop/sliding_segmented_control/commits/main)

A segmented control whose selection is marked by a **pill that slides** between
segments, rather than by a highlighted button — plus `SegmentedBody`, which
pairs the control with a body that cross-fades as the pill moves.

The selection can be tapped, **dragged** — press the pill and slide it, as on
iOS — or moved with the **arrow keys**. Segments share the width equally, take
their own width, or scroll.

Material comes from the **`material_ui`** package rather than from
`package:flutter/material.dart`, so your app has to be on `material_ui` too —
its `ThemeData` and `ColorScheme` are not the framework's. Beyond that the
control asks nothing of you: no assets, no localisations, no other pub.dev
dependency. Colours, shapes and metrics come from a `ThemeExtension` you
register, and with none registered it derives a palette from the ambient
`ColorScheme`.

Still on framework Material? Stay on `0.1.1`.

![Changing tabs: the pill slides while the body slides in behind it](screenshots/tabs.gif)

The control in three styles — default, with icons, and with a solid indicator:

![The control in three styles](screenshots/control.png)

Segments sized to their content, a scrollable track, and a badge:

![Content-sized, scrollable and badged segments](screenshots/sizing.png)

And a `SegmentedBody`, the control above the body of the selected segment:

![A SegmentedBody](screenshots/body.png)

## Install

```bash
flutter pub add sliding_segmented_control
```

Or add it to `pubspec.yaml` yourself — it is a runtime dependency:

```yaml
dependencies:
  material_ui: ">=1.0.0 <2.0.0"
  sliding_segmented_control: ">=1.7.0 <2.0.0"
```

then:

```bash
flutter pub get
```

Requires Flutter 3.44.0 or newer — Dart 3.12.0 — which is `material_ui`'s own
floor.

## Use

The control on its own, driven by you:

```dart
SlidingSegmentedControl(
  segments: const [
    Segment(label: 'Buy'),
    Segment(label: 'Sell'),
    Segment(label: 'History'),
  ],
  selectedIndex: _index,
  onSegmentChanged: (i) => setState(() => _index = i),
)
```

Or the control with its body, keeping the selection for you:

```dart
SegmentedBody(
  pages: [
    SegmentPage.of(label: 'Open', child: const OpenPositions()),
    SegmentPage.of(label: 'Closed', child: const ClosedPositions()),
  ],
)
```

Only the selected page is built, so the others cost nothing until they are
picked. Pass `selectedIndex` and `onSegmentChanged` to drive it yourself
instead.

### `SlidingSegmentedControl`

| Parameter | Default | Meaning |
| --- | --- | --- |
| `segments` | — | The segments, sharing the width equally. Must not be empty |
| `selectedIndex` | — | Index of the selected segment |
| `onSegmentChanged` | — | Called with the newly selected index, however it was picked |
| `enabled` | `true` | Whether the control accepts input at all |
| `sizing` | `equal` | `equal`, `intrinsic` or `scrollable` — see [Sizing](#sizing) |
| `axis` | `horizontal` | `Axis.vertical` stacks the segments in a column — see [Vertical](#vertical) |
| `wrapNavigation` | `false` | Whether the arrow keys wrap past the first and last segment |
| `onDisabledSegmentTap` | null | Called with the index of a disabled segment that was tapped |
| `enableDrag` | `true` | Whether the pill can be dragged between segments |
| `enableFeedback` | `true` | Whether a selection change fires haptic feedback |
| `autofocus` | `false` | Whether the selected segment takes focus on first build |
| `scrollController` | null | Controller for a `scrollable` control's scroll view |
| `duration` | 250 ms | How long the indicator takes to slide |
| `curve` | `easeInOut` | The curve it slides on |
| `height` | theme | Overrides the theme's height |
| `padding` | theme | Inset between the track edge and the segments |
| `segmentPadding` | theme | Inset between a segment's edge and its content |
| `trackRadius` / `indicatorRadius` | theme | Per-instance corner radii |
| `trackShape` / `indicatorShape` | theme | Per-instance `ShapeBorder`s, overriding the radii |
| `labelStyle` / `selectedLabelStyle` | theme | Per-instance text styles |
| `trackColor`, `indicatorColor`, `selectedLabelColor`, `unselectedLabelColor` | theme | Per-instance colours |
| `semanticLabel` | null | Screen-reader label for the control as a whole |
| `onSegmentReselected` | null | Called when the selected segment is tapped (or Space / Enter) again |
| `separatorColor` | theme | Hairlines between segments, fading out beside the indicator |
| `indicatorGradient` | theme | Gradient filling the indicator |
| `spring` | null | A `SpringDescription` that moves the indicator instead of `duration` / `curve` |
| `contentLayout` | `row` | `SegmentContentLayout.stacked` puts the icon above the label; give it a taller `height` |
| `fadeEdges` | `false` | Fades the edges of a `scrollable` control that has more segments past them |
| `confirmSegmentChange` | null | Asked before the selection moves; may be async — see [Guarding a change](#guarding-a-change) |
| `segmentBuilder` | null | Wraps or replaces what each segment draws |
| `indicatorBuilder` | null | Draws your own indicator in place of the pill |
| `onPositionChanged` | null | The indicator's continuous index as it slides or is dragged |
| `scaleHeightWithText` | `false` | Grows the control with the platform's text scale |
| `enableNumberShortcuts` | `false` | Number keys 1 to 9 select while the control has focus |

A `Segment` is a `label`, an optional `icon`, and `enabled` — a disabled
segment is dimmed and ignores input. It also takes a `semanticLabel` and a
`tooltip`, and three ways to draw something other than plain text:

| Field | What it does |
| --- | --- |
| `selectedIcon` | An icon shown instead of `icon` while the segment is selected |
| `flex` | Share of the width under `equal` sizing, relative to the other segments (default `1`) |
| `iconWidget` | A widget in place of `icon` — an avatar, an SVG, a flag. Takes the segment's colour through `IconTheme` |
| `badge` | A widget after the label — a count, a dot, a status chip |
| `child` | Replaces the icon and label outright. `label` stays on as the screen-reader text |
| `selectedColor` | Label and icon colour while this segment is selected |
| `indicatorColor` | Indicator colour under this segment; blends as it slides. A gradient takes precedence |

```dart
Segment(label: 'Inbox', icon: Icons.inbox_outlined, badge: const Text('12'))
```

`Segment` and `SegmentPage` compare by value and have a `copyWith`.

### Guarding a change

`confirmSegmentChange` is asked before the selection moves. Return false to stay
put; return a `Future` to ask the user first, and the pill waits for the answer.
A later pick or drag drops a pending one.

```dart
SlidingSegmentedControl(
  segments: segments,
  selectedIndex: _index,
  confirmSegmentChange: (i) async => !_dirty || await confirmDiscard(context),
  onSegmentChanged: (i) => setState(() => _index = i),
)
```

It guards picks made on the control; it is not consulted when you change
`selectedIndex` yourself.

### Custom segments and indicator

```dart
SlidingSegmentedControl(
  segments: segments,
  selectedIndex: _index,
  onSegmentChanged: onChanged,
  // Decorate the usual content, or return something else entirely.
  segmentBuilder: (context, index, selected, child) =>
      AnimatedScale(
        scale: selected ? 1.1 : 1,
        duration: const Duration(milliseconds: 200),
        child: child,
      ),
  // Sized to the segment it is under; `position` is its continuous index.
  indicatorBuilder: (context, position) => const DecoratedBox(
    decoration: ShapeDecoration(shape: StadiumBorder(), color: Colors.amber),
  ),
  // Keep a header, a chart or anything else in step with the pill.
  onPositionChanged: (position) => _position.value = position,
)
```

### `SegmentedFormField`

The control as a `Form` field: it keeps the selected index, takes part in
`validate`, `save` and `reset`, and shows the error underneath.

```dart
SegmentedFormField(
  segments: const [Segment(label: 'Choose'), Segment(label: 'Buy')],
  validator: (i) => i == 0 ? 'Pick a side' : null,
  onSaved: (i) => side = i,
)
```

`MultiSegmentedFormField` is the same for a `MultiSegmentedControl`, holding a
`Set<int>`:

```dart
MultiSegmentedFormField(
  segments: const [Segment(label: 'Email'), Segment(label: 'SMS')],
  validator: (s) => s!.isEmpty ? 'Pick at least one' : null,
  onSaved: (s) => channels = s!,
)
```

### `MultiSegmentedControl`

Any number of segments on at once. `minSelected` and `maxSelected` bound the
selection: a toggle that would cross either is ignored.

```dart
MultiSegmentedControl(
  segments: const [Segment(label: 'Bold'), Segment(label: 'Italic')],
  selected: styles,
  minSelected: 1,
  onChanged: (next) => setState(() => styles = next),
)
```

`onSelectionBlocked` is called with the index of a toggle those bounds ignored,
and `sizing` takes the same `SegmentSizing` values as the sliding control.

### Sizing

`sizing` decides how the segments share the control's width.

| `SegmentSizing` | What it does |
| --- | --- |
| `equal` | Every segment is the same width and the control fills its parent. The default |
| `intrinsic` | Each segment is as wide as its content and the control shrink-wraps them. Content that does not fit is squeezed proportionally rather than overflowing |
| `scrollable` | Content-sized segments in a horizontal scroll view, which keeps the selected segment in view |

The pill takes the width of whichever segment it is under, so it grows and
shrinks as it slides between segments of different widths.

Under `equal` sizing, `Segment.flex` weights the shares: a segment with
`flex: 2` is twice as wide as one with the default `1`.

### Vertical

`axis: Axis.vertical` lays the segments out in a column; the pill slides and
drags up and down. Each segment is at least the theme's `height` tall, and the
control shrink-wraps its widest segment unless you constrain its width.
`equal` makes every segment as tall as the tallest, `intrinsic` gives each its
own height, and `scrollable` scrolls vertically inside a bounded height.

```dart
SlidingSegmentedControl(
  axis: Axis.vertical,
  segments: const [Segment(label: 'Day'), Segment(label: 'Week')],
  selectedIndex: _index,
  onSegmentChanged: (i) => setState(() => _index = i),
)
```

### Dragging

Press the pill and slide it: the pill follows the pointer, ticks out haptic
feedback as it crosses into each segment, and commits to the segment nearest
where it is let go. Set `enableDrag: false` to leave dragging alone, or
`enableFeedback: false` for the haptics only. A press that starts anywhere but
on the pill is an ordinary tap.

### `SegmentedBody`

| Parameter | Default | Meaning |
| --- | --- | --- |
| `pages` | — | `SegmentPage`s: a segment and the body it shows |
| `selectedIndex` | null | Pass it to control the selection; leave null to let the widget keep it |
| `initialIndex` | `0` | The index selected first, when uncontrolled |
| `onSegmentChanged` | null | Called with the new index, in both modes |
| `sizing` | `equal` | How the control's segments share its width |
| `enableDrag` / `enableFeedback` / `autofocus` | `true` / `true` / `false` | Forwarded to the control |
| `spacing` | `14` | Gap between the control and the body |
| `controlMargin` | `zero` | Padding around the control, outside its track |
| `bodyExpanded` | `false` | Whether the body fills the remaining height |
| `maintainState` | `false` | Whether visited pages keep their state while another is shown |
| `bodyDuration` | 200 ms | How long the body takes to change |
| `bodyTransition` | `fade` | One of the ready-made transitions below |
| `transitionBuilder` | null | A transition of your own, overriding `bodyTransition` |
| `controller` | null | A `ValueNotifier<int>` that holds the selection, to move it from anywhere |
| `controlAtBottom` | `false` | Puts the control under the body |
| `onSegmentReselected` / `onSegmentLongPress` / `onDisabledSegmentTap` | null | As on `SlidingSegmentedControl` |

Leave `bodyExpanded` false inside a scroll view, where the height is unbounded.

### Body transitions

```dart
SegmentedBody(
  bodyTransition: SegmentedBodyTransition.slide,
  pages: [...],
)
```

| `SegmentedBodyTransition` | What it does |
| --- | --- |
| `fade` | The bodies cross-fade in place. The default, and the cheapest |
| `slide` | The incoming body slides in from the side the selection moved towards while the outgoing one leaves the other way, fading across |
| `scale` | The incoming body grows into place as the outgoing one shrinks away |

`slide` is direction-aware: picking a later segment brings the body in from the
end side, picking an earlier one brings it from the start side, and both are
mirrored under `TextDirection.rtl`. It reads the direction from the selection
itself, so it works the same whether the widget keeps the selection or you do.

For anything else, pass a `transitionBuilder` — it takes precedence over
`bodyTransition`:

```dart
SegmentedBody(
  transitionBuilder: (child, animation) =>
      RotationTransition(turns: animation, child: child),
  pages: [...],
)
```

## Theming

Register a `SegmentedControlTheme` so every control in the app is styled in one
place, and follows your light and dark themes:

```dart
MaterialApp(
  theme: ThemeData(
    extensions: [
      SegmentedControlTheme(
        trackColor: scheme.surfaceContainerLow,
        borderColor: scheme.outlineVariant,
        indicatorColor: scheme.primary.withValues(alpha: 0.14),
        selectedLabelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
      ),
    ],
  ),
);
```

Every field is optional beyond those five, and the widget's own parameters win
over whatever the extension says.

| Field | Default | Meaning |
| --- | --- | --- |
| `trackColor` | — | Background behind the segments |
| `borderColor` / `borderWidth` | — / `1` | The track outline. Width `0` drops it |
| `indicatorColor` | — | Fill of the sliding pill |
| `selectedLabelColor` | — | Label and icon of the selected segment |
| `unselectedLabelColor` | — | Label and icon of every other segment |
| `disabledLabelColor` | 38% of unselected | Label of disabled segments |
| `labelStyle` / `selectedLabelStyle` | ambient `bodyMedium` | Text styles. What they set wins |
| `fontFamily` | null | Swaps the typeface without touching the styles |
| `trackRadius` / `indicatorRadius` | 8 / 4 | Corner radii. Any `BorderRadiusGeometry` |
| `trackShape` / `indicatorShape` | rounded | Full `ShapeBorder`s, overriding the radii |
| `smoothCorners` | `true` | Squircle corners, or plain circular ones |
| `trackPadding` | `4` | Inset between the track edge and the segments |
| `segmentPadding` | `12` horizontal | Inset between a segment's edge and its content, which is what gives a content-sized segment its width |
| `hoverColor` | 6% of unselected | Overlay on the segment under the pointer |
| `focusColor` | 10% of unselected | Overlay on the segment holding keyboard focus |
| `focusOutlineColor` / `focusOutlineWidth` | scheme primary / `2` | The focus ring. Width `0` drops it |
| `height` | `44` | Height of the whole control |
| `iconSize` / `iconLabelSpacing` | `14` / `4` | Segment icon metrics |
| `indicatorShadows` | none | Shadows cast by the pill |
| `indicatorGradient` | null | Gradient fill of the indicator, over `indicatorColor` |
| `separatorColor` | null | Hairlines between segments. Null draws none |

With no extension registered, `SegmentedControlTheme.of` falls back to
`SegmentedControlTheme.fromScheme(Theme.of(context).colorScheme)` — a tinted
indicator on a surface track — so the control is usable with no setup.

`copyWith` and `lerp` are implemented, so the control animates across a theme
change like any other `ThemeExtension`.

### Corners

`trackRadius` and `indicatorRadius` take **any** `BorderRadiusGeometry` — one
radius for all four corners, a different radius per corner, elliptical corners,
or `BorderRadiusDirectional`, which the shape resolves against the ambient text
direction:

```dart
SlidingSegmentedControl(
  trackRadius: const BorderRadius.only(
    topLeft: Radius.circular(22),
    bottomRight: Radius.elliptical(12, 6),
  ),
  indicatorRadius: BorderRadius.circular(18),
  // …
)
```

By default the corners are drawn as a superellipse — the smoothed, iOS-style
squircle — through Flutter's own `RoundedSuperellipseBorder`, which the engine
rasterises directly. Set `smoothCorners: false` on the theme for plain circular
corners.

For corner geometry this package does not ship, pass a whole `ShapeBorder` as
`trackShape` / `indicatorShape`, on the theme or per instance. That is the seam
for a `StadiumBorder`, your own `ShapeBorder`, or a squircle from a package
such as `figma_squircle` — the shape comes from you, so the dependency stays in
your app rather than in this one:

```dart
SlidingSegmentedControl(
  trackShape: SmoothRectangleBorder(
    borderRadius: SmoothBorderRadius(cornerRadius: 8, cornerSmoothing: 1),
  ),
  // …
)
```

## Right-to-left

Segments are laid out along the text direction, so under `TextDirection.rtl`
the first segment is on the right and the pill slides leftwards. Drags and the
arrow keys mirror with it. Nothing to configure.

## Keyboard and accessibility

The control is a single tab stop, like a radio group: <kbd>Tab</kbd> reaches
the selected segment and the arrow keys move from there.

| Key | What it does |
| --- | --- |
| <kbd>←</kbd> / <kbd>→</kbd> | Moves the selection one segment, stepping over disabled ones and stopping at the ends (or wrapping, with `wrapNavigation`). Mirrored under RTL |
| <kbd>↑</kbd> / <kbd>↓</kbd> | The same, for a vertical control |
| <kbd>Home</kbd> / <kbd>End</kbd> | Moves to the first or last enabled segment |
| <kbd>Space</kbd> / <kbd>Enter</kbd> | Selects the focused segment |

The focused segment is drawn with `focusColor` behind it and a ring in
`focusOutlineColor`, and the segment under the pointer takes `hoverColor`.

Each segment is exposed as a button carrying its selected and enabled state,
with a tap action, labelled by `Segment.semanticLabel` or its label. Note the
default `height` of 44 is under the 48 dp minimum tap target — raise it on the
theme where that matters.

Animations honour the platform's reduced-motion setting
(`MediaQuery.disableAnimations`): the pill jumps and bodies swap instantly.

### `MultiSegmentedControl`

Any number of segments can be on at once. The host owns the selection:

```dart
MultiSegmentedControl(
  segments: const [Segment(label: 'Bold'), Segment(label: 'Italic')],
  selected: styles,
  onChanged: (next) => setState(() => styles = next),
)
```

The control is one tab stop (Tab lands on the last focused segment). The arrow
keys move focus between enabled segments (<kbd>←</kbd>/<kbd>→</kbd>, mirrored
under RTL; <kbd>↑</kbd>/<kbd>↓</kbd> with `axis: Axis.vertical`), wrapping at
the ends with `wrapNavigation: true`. <kbd>Space</kbd> / <kbd>Enter</kbd>
toggles the focused segment. Segments are buttons with selected and enabled state; disabled segments
(or `enabled: false`) ignore taps and keys.

## Testing against it

The sliding indicator carries `SlidingSegmentedControl.indicatorKey` and each
segment carries `SlidingSegmentedControl.segmentKey(index)`, so host tests can
find and measure them:

```dart
final pill = tester.getRect(
  find.byKey(SlidingSegmentedControl.indicatorKey),
);
final second = tester.getRect(
  find.byKey(SlidingSegmentedControl.segmentKey(1)),
);

// Drag the pill to the last segment.
await tester.drag(
  find.byKey(SlidingSegmentedControl.segmentKey(0)),
  const Offset(200, 0),
);
```

## Example

in your browser. A runnable demo of every style, including the RTL toggle, is in
[`example/`](example/lib/main.dart):

```bash
cd example && flutter run
```

The images in this README are rendered from the real widgets, so they can be
regenerated whenever the control changes:

```bash
cd example && flutter test --update-goldens test/screenshots_test.dart && flutter test tool/record_tab_gif.dart
```

## Licence

BSD-3-Clause — see [LICENSE](LICENSE).
