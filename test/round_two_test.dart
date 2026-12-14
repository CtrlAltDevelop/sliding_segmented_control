import 'package:flutter/services.dart';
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
    group('arrow keys', () {
      Widget nav({
        Axis axis = Axis.horizontal,
        bool wrap = false,
        TextDirection dir = TextDirection.ltr,
        List<bool> enabled = const [true, true, true],
        bool controlEnabled = true,
      }) => host(
        Directionality(
          textDirection: dir,
          child: MultiSegmentedControl(
            axis: axis,
            wrapNavigation: wrap,
            enabled: controlEnabled,
            segments: [
              for (var i = 0; i < enabled.length; i++)
                Segment(label: 'S$i', enabled: enabled[i]),
            ],
            selected: const {},
            onChanged: (_) {},
          ),
        ),
      );

      bool focused(WidgetTester tester, int i) =>
          Focus.of(tester.element(find.text('S$i'))).hasFocus;

      Future<void> focusFirst(WidgetTester tester) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }

      testWidgets('right and left move focus without toggling', (t) async {
        final results = <Set<int>>[];
        await t.pumpWidget(
          host(
            MultiSegmentedControl(
              segments: const [
                Segment(label: 'S0'),
                Segment(label: 'S1'),
              ],
              selected: const {},
              onChanged: results.add,
            ),
          ),
        );
        await focusFirst(t);
        expect(focused(t, 0), isTrue);

        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pump();
        expect(focused(t, 1), isTrue);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pump();
        expect(focused(t, 0), isTrue);
        expect(results, isEmpty);
      });

      testWidgets('stops at the ends without wrap', (t) async {
        await t.pumpWidget(nav());
        await focusFirst(t);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pump();
        expect(focused(t, 0), isTrue);
      });

      testWidgets('wraps when wrapNavigation is set', (t) async {
        await t.pumpWidget(nav(wrap: true));
        await focusFirst(t);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pump();
        expect(focused(t, 2), isTrue);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pump();
        expect(focused(t, 0), isTrue);
      });

      testWidgets('skips disabled segments', (t) async {
        await t.pumpWidget(nav(enabled: [true, false, true]));
        await focusFirst(t);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pump();
        expect(focused(t, 2), isTrue);
      });

      testWidgets('mirrors left and right under RTL', (t) async {
        await t.pumpWidget(nav(dir: TextDirection.rtl));
        await focusFirst(t);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pump();
        expect(focused(t, 1), isTrue);
      });

      testWidgets('vertical uses up and down only', (t) async {
        await t.pumpWidget(nav(axis: Axis.vertical));
        await focusFirst(t);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pump();
        expect(focused(t, 0), isTrue);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pump();
        expect(focused(t, 1), isTrue);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await t.pump();
        expect(focused(t, 0), isTrue);
      });

      testWidgets('is a single tab stop that follows the last focus', (
        t,
      ) async {
        await t.pumpWidget(nav());
        await focusFirst(t);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pump();
        // One tab stop: Tab cycles back to the remembered segment, not S2.
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        expect(focused(t, 1), isTrue);
      });
    });
  });
}
