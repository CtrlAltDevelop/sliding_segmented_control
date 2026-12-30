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
  final indicator = find.byKey(SlidingSegmentedControl.indicatorKey);

  const abc = [Segment(label: 'A'), Segment(label: 'B'), Segment(label: 'C')];

  group('confirmSegmentChange', () {
    late List<int> changes;
    Widget control(
      FutureOr<bool> Function(int) confirm, {
      List<Segment> segments = abc,
      int selected = 0,
    }) => host(
      SlidingSegmentedControl(
        segments: segments,
        selectedIndex: selected,
        onSegmentChanged: changes.add,
        confirmSegmentChange: confirm,
      ),
    );

    setUp(() => changes = []);

    testWidgets('vetoes or allows at once', (tester) async {
      await tester.pumpWidget(control((i) => i == 2));
      await tester.tap(seg(1));
      await tester.tap(seg(2));

      expect(changes, [2]);
    });

    testWidgets('waits for a future and stays put until then', (tester) async {
      final answer = Completer<bool>();
      await tester.pumpWidget(control((_) => answer.future));
      final start = tester.getTopLeft(indicator);
      await tester.tap(seg(1));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(tester.getTopLeft(indicator), start);

      answer.complete(true);
      await tester.pump();

      expect(changes, [1]);
    });

    testWidgets('a later pick drops the earlier answer', (tester) async {
      final answers = <int, Completer<bool>>{};
      await tester.pumpWidget(
        control((i) => (answers[i] = Completer<bool>()).future),
      );
      await tester.tap(seg(1));
      await tester.tap(seg(2));
      answers[2]!.complete(true);
      answers[1]!.complete(true);
      await tester.pump();

      expect(changes, [2]);
    });

    testWidgets('a change of segments or removal drops it', (tester) async {
      final first = Completer<bool>();
      await tester.pumpWidget(control((_) => first.future));
      await tester.tap(seg(2));
      await tester.pumpWidget(
        control((_) => first.future, segments: abc.sublist(0, 2)),
      );
      first.complete(true);
      await tester.pump();

      final second = Completer<bool>();
      await tester.pumpWidget(control((_) => second.future));
      await tester.tap(seg(1));
      await tester.pumpWidget(const SizedBox());
      second.complete(true);
      await tester.pump();

      expect(changes, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('segmentBuilder wraps the usual content', (tester) async {
    await tester.pumpWidget(
      host(
        SlidingSegmentedControl(
          segments: abc,
          selectedIndex: 1,
          onSegmentChanged: (_) {},
          segmentBuilder: (context, i, selected, child) =>
              Stack(children: [child, Text('$i $selected')]),
        ),
      ),
    );

    expect(find.text('A'), findsOneWidget);
    expect(find.text('0 false'), findsOneWidget);
    expect(find.text('1 true'), findsOneWidget);
  });

  testWidgets('indicatorBuilder draws the indicator as it moves', (
    tester,
  ) async {
    final positions = <double>[];
    Widget control(int selected) => host(
      SlidingSegmentedControl(
        segments: abc,
        selectedIndex: selected,
        onSegmentChanged: (_) {},
        indicatorBuilder: (context, position) {
          positions.add(position);
          return const ColoredBox(color: Color(0xFF000000), key: Key('mine'));
        },
      ),
    );
    await tester.pumpWidget(control(0));
    await tester.pumpWidget(control(2));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byKey(const Key('mine'))),
      tester.getSize(seg(2)),
    );
    expect(positions.first, 0);
    expect(positions.last, 2);
    expect(positions.length, greaterThan(2));
  });

  testWidgets('onPositionChanged follows the slide', (tester) async {
    final positions = <double>[];
    Widget control(int selected) => host(
      SlidingSegmentedControl(
        segments: abc,
        selectedIndex: selected,
        onSegmentChanged: (_) {},
        onPositionChanged: positions.add,
      ),
    );
    await tester.pumpWidget(control(0));
    await tester.pumpWidget(control(2));
    await tester.pumpAndSettle();

    expect(positions.last, 2);
    expect(positions.any((p) => p > 0 && p < 2), isTrue);
  });

  testWidgets('onPositionChanged may setState under reduced motion', (
    tester,
  ) async {
    var selected = 0;
    var position = 0.0;
    late StateSetter update;
    await tester.pumpWidget(
      host(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SlidingSegmentedControl(
                segments: abc,
                selectedIndex: selected,
                onSegmentChanged: (_) {},
                onPositionChanged: (p) => setState(() => position = p),
              );
            },
          ),
        ),
      ),
    );
    update(() => selected = 2);
    await tester.pumpAndSettle();

    expect(position, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scaleHeightWithText grows with the text, never shrinks', (
    tester,
  ) async {
    Future<double> height(double scale) async {
      await tester.pumpWidget(
        host(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: SlidingSegmentedControl(
              segments: abc,
              selectedIndex: 0,
              scaleHeightWithText: true,
              onSegmentChanged: (_) {},
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(SlidingSegmentedControl)).height;
    }

    expect(await height(0.5), 44);
    expect(await height(2), 88);
  });

  testWidgets('number keys select when enabled', (tester) async {
    final changes = <int>[];
    Widget control({required bool numbers}) => host(
      SlidingSegmentedControl(
        segments: const [
          Segment(label: 'A'),
          Segment(label: 'B', enabled: false),
          Segment(label: 'C'),
        ],
        selectedIndex: 0,
        autofocus: true,
        enableNumberShortcuts: numbers,
        onSegmentChanged: changes.add,
      ),
    );
    await tester.pumpWidget(control(numbers: false));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    expect(changes, isEmpty);

    await tester.pumpWidget(control(numbers: true));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);

    expect(changes, [2]);
  });

  group('MultiSegmentedControl', () {
    const uneven = [
      Segment(label: 'A'),
      Segment(label: 'A much longer one', tooltip: 'long'),
    ];

    Widget multi(SegmentSizing sizing, {Axis axis = Axis.horizontal}) => host(
      Align(
        child: MultiSegmentedControl(
          segments: uneven,
          selected: const {},
          sizing: sizing,
          axis: axis,
          onChanged: (_) {},
        ),
      ),
    );

    testWidgets('sizes segments by content', (tester) async {
      await tester.pumpWidget(multi(SegmentSizing.intrinsic));

      final short = tester.getSize(find.byType(GestureDetector).first);
      final control = tester.getSize(find.byType(MultiSegmentedControl));
      expect(short.width, lessThan(control.width / 2));
      // The track less its padding and border.
      expect(short.height, 34);
      expect(tester.takeException(), isNull);
    });

    testWidgets('scrolls, and stacks vertically', (tester) async {
      await tester.pumpWidget(multi(SegmentSizing.scrollable));
      expect(find.byType(SingleChildScrollView), findsOneWidget);

      await tester.pumpWidget(
        multi(SegmentSizing.intrinsic, axis: Axis.vertical),
      );
      expect(
        tester.getTopLeft(find.text('A much longer one')).dy,
        greaterThan(tester.getTopLeft(find.text('A')).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('reports a blocked toggle', (tester) async {
      final blocked = <int>[];
      await tester.pumpWidget(
        host(
          MultiSegmentedControl(
            segments: abc,
            selected: const {0},
            minSelected: 1,
            maxSelected: 1,
            onSelectionBlocked: blocked.add,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.text('A'));
      await tester.tap(find.text('B'));

      expect(blocked, [0, 1]);
    });
  });

  testWidgets('MultiSegmentedFormField validates, saves and resets', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    Set<int>? saved;
    await tester.pumpWidget(
      host(
        Form(
          key: form,
          child: MultiSegmentedFormField(
            segments: abc,
            validator: (s) => s!.isEmpty ? 'Pick one' : null,
            onSaved: (s) => saved = s,
          ),
        ),
      ),
    );
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Pick one'), findsOneWidget);

    await tester.tap(find.text('B'));
    await tester.pump();
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved, {1});

    form.currentState!.reset();
    await tester.pump();
    expect(form.currentState!.validate(), isFalse);
  });

  group('SegmentedBody', () {
    final pages = [
      SegmentPage.of(label: 'A', child: const Text('page A')),
      SegmentPage.of(label: 'B', child: const Text('page B')),
      SegmentPage.of(label: 'C', enabled: false, child: const Text('page C')),
    ];

    testWidgets('follows and writes its controller', (tester) async {
      final controller = ValueNotifier(1);
      final other = ValueNotifier(0);
      addTearDown(controller.dispose);
      addTearDown(other.dispose);
      Widget body(ValueNotifier<int>? c) =>
          host(SegmentedBody(controller: c, pages: pages));

      await tester.pumpWidget(body(controller));
      expect(find.text('page B'), findsOneWidget);

      controller.value = 0;
      await tester.pumpAndSettle();
      expect(find.text('page A'), findsOneWidget);

      await tester.tap(seg(1));
      await tester.pumpAndSettle();
      expect(controller.value, 1);

      await tester.pumpWidget(body(other));
      await tester.pumpAndSettle();
      expect(find.text('page A'), findsOneWidget);

      await tester.pumpWidget(body(null));
      await tester.pumpAndSettle();
      expect(find.text('page A'), findsOneWidget);
      other.value = 1;
      await tester.pumpAndSettle();
      expect(find.text('page A'), findsOneWidget);
    });

    testWidgets('puts the control at the bottom', (tester) async {
      await tester.pumpWidget(
        host(SegmentedBody(controlAtBottom: true, pages: pages)),
      );

      expect(
        tester.getTopLeft(seg(0)).dy,
        greaterThan(tester.getTopLeft(find.text('page A')).dy),
      );
    });

    testWidgets('forwards reselect, long press and disabled taps', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(
        host(
          SegmentedBody(
            pages: pages,
            onSegmentReselected: (i) => log.add('again $i'),
            onSegmentLongPress: (i) => log.add('long $i'),
            onDisabledSegmentTap: (i) => log.add('disabled $i'),
          ),
        ),
      );
      await tester.tap(seg(0));
      await tester.longPress(seg(1));
      await tester.tap(seg(2));

      expect(log, ['again 0', 'long 1', 'disabled 2']);
    });
  });
}
