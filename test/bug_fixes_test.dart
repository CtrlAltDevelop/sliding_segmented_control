import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sliding_segmented_control/sliding_segmented_control.dart';

class _Probe extends StatefulWidget {
  const _Probe(this.onInit);
  final VoidCallback onInit;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const Text('probe');
}

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  );

  testWidgets('hover and focus keep stateful segment content alive', (
    tester,
  ) async {
    var inits = 0;
    await tester.pumpWidget(
      host(
        SlidingSegmentedControl(
          segments: [
            Segment(label: 'A', child: _Probe(() => inits++)),
            const Segment(label: 'B'),
          ],
          selectedIndex: 0,
          onSegmentChanged: (_) {},
          autofocus: true,
        ),
      ),
    );
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await tester.pump();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('probe')));
    await tester.pump();
    await mouse.moveTo(Offset.zero);
    await tester.pump();

    expect(inits, 1);
  });

  testWidgets('MultiSegmentedControl highlights a hovered segment', (
    tester,
  ) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await tester.pumpWidget(
      host(
        MultiSegmentedControl(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B'),
          ],
          selected: const {},
          onChanged: (_) {},
        ),
      ),
    );
    Finder overlay() => find.ancestor(
      of: find.text('A'),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is ShapeDecoration &&
            (w.decoration as ShapeDecoration).color != null,
      ),
    );
    final before = overlay().evaluate().length;

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('A')));
    await tester.pump();

    expect(overlay().evaluate().length, before + 1);
  });

  testWidgets('MultiSegmentedControl draws the whole Segment', (tester) async {
    await tester.pumpWidget(
      host(
        MultiSegmentedControl(
          segments: const [
            Segment(label: 'hidden', child: Text('custom')),
            Segment(label: 'B', badge: Text('9'), subtitle: 'sub'),
            Segment(label: 'C', iconWidget: FlutterLogo()),
            Segment(label: 'D', loading: true),
          ],
          selected: const {},
          onChanged: (_) {},
          height: 60,
        ),
      ),
    );

    expect(find.text('custom'), findsOneWidget);
    expect(find.text('hidden'), findsNothing);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('sub'), findsOneWidget);
    expect(find.byType(FlutterLogo), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('vertical MultiSegmentedControl lays out in a scroll view', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        SingleChildScrollView(
          child: MultiSegmentedControl(
            axis: Axis.vertical,
            segments: const [
              Segment(label: 'A'),
              Segment(label: 'B'),
            ],
            selected: const {0},
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getCenter(find.text('B')).dy - tester.getCenter(find.text('A')).dy,
      44,
    );
  });

  testWidgets('swiping the body does not select a loading segment', (
    tester,
  ) async {
    final changed = <int>[];
    await tester.pumpWidget(
      host(
        SegmentedBody(
          enableSwipe: true,
          onSegmentChanged: changed.add,
          pages: [
            SegmentPage.of(
              label: 'A',
              child: const SizedBox(height: 100, child: Text('first')),
            ),
            SegmentPage.of(label: 'B', loading: true, child: const Text('b')),
          ],
        ),
      ),
    );

    await tester.fling(find.text('first'), const Offset(-200, 0), 1000);
    await tester.pump(const Duration(seconds: 1));

    expect(changed, isEmpty);
  });
}
