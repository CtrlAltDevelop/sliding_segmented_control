import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sliding_segmented_control/sliding_segmented_control.dart';
import 'package:sliding_segmented_control/src/segmented_track.dart';

void main() {
  Widget host(
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    double? width = 300,
    double? height,
  }) => MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Center(
          child: SizedBox(width: width, height: height, child: child),
        ),
      ),
    ),
  );

  const three = [
    Segment(label: 'One'),
    Segment(label: 'Two'),
    Segment(label: 'Three'),
  ];

  Finder seg(int i) => find.byKey(SlidingSegmentedControl.segmentKey(i));
  final pill = find.byKey(SlidingSegmentedControl.indicatorKey);

  Widget control({
    List<Segment> segments = three,
    int selected = 0,
    ValueChanged<int>? onChanged,
    Axis axis = Axis.horizontal,
    SegmentSizing sizing = SegmentSizing.equal,
    bool wrap = false,
    ValueChanged<int>? onDisabledTap,
    bool enabled = true,
  }) => SlidingSegmentedControl(
    segments: segments,
    selectedIndex: selected,
    onSegmentChanged: onChanged ?? (_) {},
    axis: axis,
    sizing: sizing,
    wrapNavigation: wrap,
    onDisabledSegmentTap: onDisabledTap,
    enabled: enabled,
    autofocus: true,
  );

  RenderSegmentedTrack track(WidgetTester tester) =>
      tester.renderObject<RenderSegmentedTrack>(find.byType(SegmentedTrack));

  group('Segment', () {
    test('copyWith, equality and hashCode cover the new fields', () {
      const base = Segment(
        label: 'A',
        icon: Icons.add,
        selectedIcon: Icons.check,
        flex: 2,
      );
      final copy = base.copyWith(label: 'B');
      expect(copy.selectedIcon, Icons.check);
      expect(copy.flex, 2);
      expect(base.copyWith(), base);
      expect(base.copyWith().hashCode, base.hashCode);
      expect(base.copyWith(flex: 3), isNot(base));
      expect(base.copyWith(selectedIcon: Icons.close), isNot(base));
    });

    test('rejects a non-positive flex', () {
      expect(() => Segment(label: 'A', flex: 0), throwsAssertionError);
    });

    test('SegmentPage.of forwards selectedIcon and flex', () {
      final page = SegmentPage.of(
        label: 'A',
        child: const SizedBox(),
        selectedIcon: Icons.check,
        flex: 2,
      );
      expect(page.segment.selectedIcon, Icons.check);
      expect(page.segment.flex, 2);
    });
  });

  group('selectedIcon', () {
    testWidgets('shows the selected icon only on the selected segment', (
      tester,
    ) async {
      const segments = [
        Segment(label: 'A', icon: Icons.add, selectedIcon: Icons.check),
        Segment(label: 'B', icon: Icons.add, selectedIcon: Icons.check),
      ];
      await tester.pumpWidget(host(control(segments: segments)));
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(
        tester
            .getRect(seg(0))
            .contains(tester.getCenter(find.byIcon(Icons.check))),
        isTrue,
      );

      await tester.pumpWidget(host(control(segments: segments, selected: 1)));
      expect(
        tester
            .getRect(seg(1))
            .contains(tester.getCenter(find.byIcon(Icons.check))),
        isTrue,
      );
    });
  });

  group('flex', () {
    testWidgets('shares the width in proportion to flex', (tester) async {
      const segments = [
        Segment(label: 'A', flex: 2),
        Segment(label: 'B'),
        Segment(label: 'C'),
      ];
      await tester.pumpWidget(host(control(segments: segments)));

      final a = tester.getSize(seg(0)).width;
      final b = tester.getSize(seg(1)).width;
      expect(a, closeTo(b * 2, 0.01));
      expect(a + b * 2, closeTo(290, 0.5));
    });

    testWidgets('the pill takes the width of a heavier segment', (
      tester,
    ) async {
      const segments = [Segment(label: 'A', flex: 3), Segment(label: 'B')];
      await tester.pumpWidget(host(control(segments: segments)));
      expect(tester.getSize(pill).width, tester.getSize(seg(0)).width);
    });
  });

  group('onDisabledSegmentTap', () {
    const segments = [Segment(label: 'A'), Segment(label: 'B', enabled: false)];

    testWidgets('reports a tap on a disabled segment', (tester) async {
      final taps = <int>[];
      final changes = <int>[];
      await tester.pumpWidget(
        host(
          control(
            segments: segments,
            onChanged: changes.add,
            onDisabledTap: taps.add,
          ),
        ),
      );
      await tester.tap(seg(1));
      expect(taps, [1]);
      expect(changes, isEmpty);
    });

    testWidgets('is silent for an enabled segment', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        host(control(segments: segments, onDisabledTap: taps.add)),
      );
      await tester.tap(seg(0));
      expect(taps, isEmpty);
    });

    testWidgets('is silent when the whole control is disabled', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        host(
          control(segments: segments, enabled: false, onDisabledTap: taps.add),
        ),
      );
      await tester.tap(seg(1));
      expect(taps, isEmpty);
    });
  });

  group('wrapNavigation', () {
    testWidgets('arrow right from the last segment wraps to the first', (
      tester,
    ) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(selected: 2, onChanged: changes.add, wrap: true)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(changes, [0]);
    });

    testWidgets('arrow left from the first segment wraps to the last', (
      tester,
    ) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(onChanged: changes.add, wrap: true)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(changes, [2]);
    });

    testWidgets('wrapping skips disabled segments', (tester) async {
      final changes = <int>[];
      const segments = [
        Segment(label: 'A'),
        Segment(label: 'B', enabled: false),
        Segment(label: 'C'),
      ];
      await tester.pumpWidget(
        host(
          control(
            segments: segments,
            selected: 2,
            onChanged: changes.add,
            wrap: true,
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(changes, [0]);
    });

    testWidgets('stops at the ends by default', (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(selected: 2, onChanged: changes.add)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(changes, isEmpty);
    });
  });

  group('vertical axis', () {
    testWidgets('stacks the segments top to bottom', (tester) async {
      await tester.pumpWidget(host(control(axis: Axis.vertical)));
      final r0 = tester.getRect(seg(0));
      final r1 = tester.getRect(seg(1));
      final r2 = tester.getRect(seg(2));
      expect(r1.top, closeTo(r0.bottom, 0.01));
      expect(r2.top, closeTo(r1.bottom, 0.01));
      expect(r0.left, r1.left);
      expect(r0.height, greaterThanOrEqualTo(44));
      expect(r0.height, r1.height);
    });

    testWidgets('the pill sits on, and slides to, the selected segment', (
      tester,
    ) async {
      await tester.pumpWidget(host(control(axis: Axis.vertical)));
      expect(tester.getRect(pill), tester.getRect(seg(0)));

      await tester.pumpWidget(host(control(axis: Axis.vertical, selected: 2)));
      await tester.pumpAndSettle();
      expect(tester.getRect(pill), tester.getRect(seg(2)));
    });

    testWidgets('tapping selects a segment', (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(axis: Axis.vertical, onChanged: changes.add)),
      );
      await tester.tap(seg(1));
      expect(changes, [1]);
    });

    testWidgets('up and down arrows move the selection', (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(axis: Axis.vertical, selected: 1, onChanged: changes.add)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(changes, [2]);
      changes.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(changes, [0]);
    });

    testWidgets('left and right arrows do nothing', (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(axis: Axis.vertical, selected: 1, onChanged: changes.add)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(changes, isEmpty);
    });

    testWidgets('arrows are not mirrored under rtl', (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(
          control(axis: Axis.vertical, onChanged: changes.add),
          direction: TextDirection.rtl,
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(changes, [1]);
    });

    testWidgets('dragging the pill down selects a later segment', (
      tester,
    ) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(control(axis: Axis.vertical, onChanged: changes.add)),
      );
      final start = tester.getCenter(seg(0));
      final end = tester.getCenter(seg(2));

      final gesture = await tester.startGesture(start);
      await gesture.moveTo(Offset(start.dx, (start.dy + end.dy) / 2));
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(changes.last, 2);
    });

    testWidgets('skips a disabled segment when moving with the keys', (
      tester,
    ) async {
      final changes = <int>[];
      const segments = [
        Segment(label: 'A'),
        Segment(label: 'B', enabled: false),
        Segment(label: 'C'),
      ];
      await tester.pumpWidget(
        host(
          control(
            axis: Axis.vertical,
            segments: segments,
            onChanged: changes.add,
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(changes, [2]);
    });

    const mixed = [
      Segment(label: 'Short'),
      Segment(label: 'Tall', child: SizedBox(height: 90, width: 40)),
    ];

    testWidgets('intrinsic sizing gives each segment its own height', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          control(
            axis: Axis.vertical,
            segments: mixed,
            sizing: SegmentSizing.intrinsic,
          ),
        ),
      );
      expect(tester.getSize(seg(0)).height, 44);
      expect(tester.getSize(seg(1)).height, 90);
    });

    testWidgets('equal sizing gives every segment the tallest height', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(control(axis: Axis.vertical, segments: mixed)),
      );
      expect(tester.getSize(seg(0)).height, 90);
      expect(tester.getSize(seg(1)).height, 90);
    });

    testWidgets('equal sizing fills a tight height', (tester) async {
      await tester.pumpWidget(host(control(axis: Axis.vertical), height: 300));
      final total = [
        for (var i = 0; i < 3; i++) tester.getSize(seg(i)).height,
      ].reduce((a, b) => a + b);
      expect(total, closeTo(290, 0.5));
    });

    testWidgets('squeezes intrinsic segments into a bounded height', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          control(axis: Axis.vertical, sizing: SegmentSizing.intrinsic),
          height: 90,
        ),
      );
      final total = [
        for (var i = 0; i < 3; i++) tester.getSize(seg(i)).height,
      ].reduce((a, b) => a + b);
      expect(total, lessThanOrEqualTo(90));
      expect(tester.takeException(), isNull);
    });

    testWidgets('scrollable scrolls vertically and keeps selection in view', (
      tester,
    ) async {
      final many = [for (var i = 0; i < 12; i++) Segment(label: 'Item $i')];
      await tester.pumpWidget(
        host(
          control(
            axis: Axis.vertical,
            segments: many,
            selected: 11,
            sizing: SegmentSizing.scrollable,
          ),
          height: 200,
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scrollable.position.axis, Axis.vertical);
      expect(scrollable.position.pixels, greaterThan(0));
    });

    testWidgets('the track reports vertical segment extents', (tester) async {
      await tester.pumpWidget(host(control(axis: Axis.vertical)));
      final render = track(tester);
      expect(render.axis, Axis.vertical);
      expect(render.segmentLefts, hasLength(3));
      expect(render.segmentLefts[1], render.segmentWidths[0]);
      expect(render.indexForOffset(render.segmentLefts[2] + 1), 2);
    });
  });

  group('measurement cache', () {
    testWidgets('sliding the pill does not re-measure the segments', (
      tester,
    ) async {
      await tester.pumpWidget(host(control()));
      final render = track(tester);
      final before = render.segmentLayoutCount;

      await tester.pumpWidget(host(control(selected: 2)));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(render.segmentLayoutCount, before);
      expect(tester.getRect(pill), tester.getRect(seg(2)));
    });

    testWidgets('a change of sizing re-measures the segments', (tester) async {
      await tester.pumpWidget(host(control()));
      final render = track(tester);
      final before = render.segmentLayoutCount;

      await tester.pumpWidget(host(control(sizing: SegmentSizing.intrinsic)));
      expect(render.segmentLayoutCount, greaterThan(before));
    });

    testWidgets('new constraints re-measure the segments', (tester) async {
      await tester.pumpWidget(host(control()));
      final wide = tester.getSize(seg(0)).width;

      await tester.pumpWidget(host(control(), width: 200));
      expect(tester.getSize(seg(0)).width, lessThan(wide));
    });

    testWidgets('changed segment content re-measures the segments', (
      tester,
    ) async {
      const short = [Segment(label: 'A'), Segment(label: 'B')];
      const longer = [
        Segment(label: 'A'),
        Segment(label: 'A much longer label'),
      ];
      await tester.pumpWidget(
        host(
          control(segments: short, sizing: SegmentSizing.intrinsic),
          width: null,
        ),
      );
      final before = tester.getSize(seg(1)).width;

      await tester.pumpWidget(
        host(
          control(segments: longer, sizing: SegmentSizing.intrinsic),
          width: null,
        ),
      );
      expect(tester.getSize(seg(1)).width, greaterThan(before));
    });
  });

  testWidgets('a disabled segment is exposed as disabled', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        control(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B', enabled: false),
          ],
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('B')),
      matchesSemantics(
        label: 'B',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasSelectedState: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a vertical drag survives the control being disabled', (
    tester,
  ) async {
    await tester.pumpWidget(host(control(axis: Axis.vertical)));
    final gesture = await tester.startGesture(
      tester.getCenter(seg(0)),
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveBy(const Offset(0, 20));
    await tester.pumpWidget(host(control(axis: Axis.vertical, enabled: false)));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
