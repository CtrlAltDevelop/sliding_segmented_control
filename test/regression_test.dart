import 'dart:async';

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

  const abc = [Segment(label: 'A'), Segment(label: 'B'), Segment(label: 'C')];

  testWidgets('a scrollable control does not scroll the page around it', (
    tester,
  ) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      host(
        SingleChildScrollView(
          controller: page,
          child: Column(
            children: [
              const SizedBox(height: 900),
              SlidingSegmentedControl(
                sizing: SegmentSizing.scrollable,
                segments: [
                  for (var i = 0; i < 12; i++) Segment(label: 'Segment $i'),
                ],
                selectedIndex: 11,
                onSegmentChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(page.offset, 0);
    final inner = tester.state<ScrollableState>(find.byType(Scrollable).last);
    expect(inner.position.pixels, greaterThan(0));
  });

  testWidgets('a scrollable control scrolls again after a sizing change', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    Widget control(SegmentSizing sizing) => host(
      SlidingSegmentedControl(
        sizing: sizing,
        scrollController: scroll,
        segments: [for (var i = 0; i < 12; i++) Segment(label: 'Segment $i')],
        selectedIndex: 11,
        onSegmentChanged: (_) {},
      ),
    );

    await tester.pumpWidget(control(SegmentSizing.scrollable));
    await tester.pumpAndSettle();
    await tester.pumpWidget(control(SegmentSizing.equal));
    await tester.pumpWidget(control(SegmentSizing.scrollable));
    await tester.pumpAndSettle();

    expect(scroll.offset, greaterThan(0));
  });

  testWidgets('segments removed mid-drag do not throw on release', (
    tester,
  ) async {
    Widget control(List<Segment> segments, int selected) => host(
      SlidingSegmentedControl(
        segments: segments,
        selectedIndex: selected,
        onSegmentChanged: (_) {},
      ),
    );
    await tester.pumpWidget(control(abc, 2));
    final gesture = await tester.startGesture(tester.getCenter(seg(2)));
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.moveBy(const Offset(28, 0));
    await tester.pump();
    await tester.pumpWidget(control(abc.sublist(0, 2), 1));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('a multi-select segment shows its tooltip', (tester) async {
    await tester.pumpWidget(
      host(
        MultiSegmentedControl(
          segments: const [Segment(label: 'B', tooltip: 'Bold')],
          selected: const {},
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.byTooltip('Bold'), findsOneWidget);
  });

  testWidgets('stale indices do not count towards maxSelected', (tester) async {
    Set<int>? next;
    await tester.pumpWidget(
      host(
        MultiSegmentedControl(
          segments: abc,
          selected: const {7},
          maxSelected: 1,
          onChanged: (s) => next = s,
        ),
      ),
    );
    await tester.tap(find.text('A'));

    expect(next, {0});
  });

  testWidgets('a subtitle is announced to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        SlidingSegmentedControl(
          height: 60,
          segments: const [Segment(label: 'A', subtitle: '12 open')],
          selectedIndex: 0,
          onSegmentChanged: (_) {},
        ),
      ),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('A')),
      isSemantics(label: 'A', hint: '12 open'),
    );
    handle.dispose();
  });

  testWidgets('a body handed back to itself keeps the shown page', (
    tester,
  ) async {
    Widget body(int? selected) => host(
      SegmentedBody(
        selectedIndex: selected,
        pages: [
          SegmentPage.of(label: 'A', child: const Text('page A')),
          SegmentPage.of(label: 'B', child: const Text('page B')),
        ],
      ),
    );
    await tester.pumpWidget(body(1));
    await tester.pumpWidget(body(null));
    await tester.pumpAndSettle();

    expect(find.text('page B'), findsOneWidget);
  });

  testWidgets('moving the control under the body keeps page state', (
    tester,
  ) async {
    Widget body({required bool bottom, required bool keep}) => host(
      SizedBox(
        height: 300,
        child: SegmentedBody(
          controlAtBottom: bottom,
          maintainState: keep,
          bodyExpanded: keep,
          pages: [SegmentPage.of(label: 'A', child: const TextField())],
        ),
      ),
    );
    for (final keep in [true, false]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(body(bottom: false, keep: keep));
      await tester.enterText(find.byType(TextField), 'typed');
      await tester.pumpWidget(body(bottom: true, keep: keep));
      await tester.pumpAndSettle();

      expect(find.text('typed'), findsOneWidget, reason: 'expanded: $keep');
    }
  });

  testWidgets('arrow keys scroll a scrollable multi-select to focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        MultiSegmentedControl(
          sizing: SegmentSizing.scrollable,
          segments: [for (var i = 0; i < 12; i++) Segment(label: 'Segment $i')],
          selected: const {},
          onChanged: (_) {},
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    for (var i = 0; i < 11; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
    }

    final control = tester.getRect(find.byType(MultiSegmentedControl));
    final last = tester.getRect(find.text('Segment 11'));
    expect(last.right, lessThanOrEqualTo(control.right));
    expect(last.left, greaterThanOrEqualTo(control.left));
  });

  group('a pending confirmation is dropped', () {
    Future<List<int>> run(
      WidgetTester tester,
      Future<void> Function(Widget Function(int) control) interrupt,
    ) async {
      final changes = <int>[];
      final answer = Completer<bool>();
      Widget control(int selected) => host(
        SlidingSegmentedControl(
          segments: abc,
          selectedIndex: selected,
          autofocus: true,
          enableNumberShortcuts: true,
          onSegmentChanged: changes.add,
          confirmSegmentChange: (_) => answer.future,
        ),
      );
      await tester.pumpWidget(control(0));
      await tester.pumpAndSettle();
      await tester.tap(seg(1));
      await interrupt(control);
      answer.complete(true);
      await tester.pump();
      return changes;
    }

    testWidgets('by the current number key', (tester) async {
      final changes = await run(
        tester,
        (_) => tester.sendKeyEvent(LogicalKeyboardKey.digit1),
      );
      expect(changes, isEmpty);
    });

    testWidgets('by starting a drag', (tester) async {
      late TestGesture gesture;
      final changes = await run(tester, (_) async {
        gesture = await tester.startGesture(tester.getCenter(seg(0)));
        await gesture.moveBy(const Offset(30, 0));
      });
      await gesture.cancel();
      expect(changes, isEmpty);
    });

    testWidgets('by the host moving the selection', (tester) async {
      final changes = await run(
        tester,
        (control) => tester.pumpWidget(control(2)),
      );
      expect(changes, isEmpty);
    });
  });

  // The web maps Enter to ButtonActivateIntent, which the VM never sends by key.
  testWidgets('the focused segment answers the web Enter intent', (
    tester,
  ) async {
    final single = <int>[];
    final multi = <Set<int>>[];
    const segments = [Segment(label: 'A'), Segment(label: 'B')];
    for (final control in [
      SlidingSegmentedControl(
        segments: segments,
        selectedIndex: 0,
        autofocus: true,
        onSegmentChanged: single.add,
        onSegmentReselected: single.add,
      ),
      MultiSegmentedControl(
        segments: segments,
        selected: const {},
        onChanged: multi.add,
      ),
    ]) {
      await tester.pumpWidget(host(control));
      if (control is MultiSegmentedControl) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pump();
      Actions.invoke(primaryFocus!.context!, const ButtonActivateIntent());
    }
    expect(single, [0]);
    expect(multi, [
      {0},
    ]);
  });
}
