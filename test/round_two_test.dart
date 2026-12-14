import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sliding_segmented_control/sliding_segmented_control.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  );

  Finder seg(int i) => find.byKey(SlidingSegmentedControl.segmentKey(i));

  Widget control({
    required List<Segment> segments,
    int selected = 0,
    ValueChanged<int>? onChanged,
    double? height,
    ValueChanged<int>? onLongPress,
    SegmentIndicatorStyle style = SegmentIndicatorStyle.pill,
  }) => host(
    SlidingSegmentedControl(
      segments: segments,
      selectedIndex: selected,
      onSegmentChanged: onChanged ?? (_) {},
      height: height,
      onSegmentLongPress: onLongPress,
      indicatorStyle: style,
      underlineThickness: 3,
    ),
  );

  group('Segment.loading', () {
    testWidgets('shows a spinner and ignores taps', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        control(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B', loading: true),
          ],
          onChanged: taps.add,
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(seg(1));
      await tester.pump();
      expect(taps, isEmpty);
    });
  });

  group('Segment.subtitle', () {
    testWidgets('renders a second line under the label', (tester) async {
      await tester.pumpWidget(
        control(
          segments: const [
            Segment(label: 'Daily', subtitle: '24h'),
            Segment(label: 'Weekly'),
          ],
          height: 56,
        ),
      );

      expect(find.text('24h'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('24h')).dy,
        greaterThan(tester.getTopLeft(find.text('Daily')).dy),
      );
    });
  });

  group('onSegmentLongPress', () {
    testWidgets('reports the long-pressed index without selecting it', (
      tester,
    ) async {
      final pressed = <int>[];
      final changed = <int>[];
      await tester.pumpWidget(
        control(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B'),
          ],
          onChanged: changed.add,
          onLongPress: pressed.add,
        ),
      );

      await tester.longPress(seg(1));
      await tester.pump();

      expect(pressed, [1]);
      expect(changed, isEmpty);
    });

    testWidgets('is not called for a disabled segment', (tester) async {
      final pressed = <int>[];
      await tester.pumpWidget(
        control(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B', enabled: false),
          ],
          onLongPress: pressed.add,
        ),
      );

      await tester.longPress(seg(1));
      await tester.pump();

      expect(pressed, isEmpty);
    });
  });

  group('SegmentIndicatorStyle.underline', () {
    final pill = find.byKey(SlidingSegmentedControl.indicatorKey);
    final line = find.byKey(SlidingSegmentedControl.underlineKey);

    testWidgets('draws a thin line along the bottom of the segment', (
      tester,
    ) async {
      await tester.pumpWidget(
        control(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B'),
          ],
          style: SegmentIndicatorStyle.underline,
        ),
      );

      expect(line, findsOneWidget);
      expect(tester.getSize(line).height, 3);
      expect(tester.getBottomLeft(line).dy, tester.getBottomLeft(pill).dy);
      expect(tester.getSize(line).width, tester.getSize(pill).width);
    });

    testWidgets('the pill style has no underline', (tester) async {
      await tester.pumpWidget(
        control(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B'),
          ],
        ),
      );

      expect(line, findsNothing);
    });
  });

  group('MultiSegmentedControl', () {
    Widget multi(Set<int> selected, ValueChanged<Set<int>> onChanged) => host(
      MultiSegmentedControl(
        segments: const [
          Segment(label: 'A'),
          Segment(label: 'B'),
          Segment(label: 'C', enabled: false),
        ],
        selected: selected,
        onChanged: onChanged,
      ),
    );

    testWidgets('toggles segments on and off', (tester) async {
      final results = <Set<int>>[];
      await tester.pumpWidget(multi({0}, results.add));

      await tester.tap(find.text('B'));
      await tester.tap(find.text('A'));

      expect(results, [
        {0, 1},
        <int>{},
      ]);
    });

    testWidgets('ignores disabled segments', (tester) async {
      final results = <Set<int>>[];
      await tester.pumpWidget(multi({0}, results.add));

      await tester.tap(find.text('C'));

      expect(results, isEmpty);
    });

    testWidgets('exposes selected state to semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(multi({1}, (_) {}));

      expect(
        tester.getSemantics(find.text('B')),
        matchesSemantics(
          label: 'B',
          isButton: true,
          isSelected: true,
          isEnabled: true,
          hasEnabledState: true,
          hasSelectedState: true,
          hasTapAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });
  });
}
