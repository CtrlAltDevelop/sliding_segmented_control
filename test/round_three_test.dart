import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sliding_segmented_control/sliding_segmented_control.dart';
import 'package:sliding_segmented_control/src/edge_fade.dart';
import 'package:sliding_segmented_control/src/segmented_track.dart';

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _count++),
    child: Text('count $_count'),
  );
}

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  );

  Finder seg(int i) => find.byKey(SlidingSegmentedControl.segmentKey(i));
  final indicator = find.byKey(SlidingSegmentedControl.indicatorKey);

  const ab = [Segment(label: 'A'), Segment(label: 'B')];

  Widget control({
    List<Segment> segments = ab,
    int selected = 0,
    ValueChanged<int>? onChanged,
    ValueChanged<int>? onReselected,
    Color? separatorColor,
    Gradient? gradient,
    SpringDescription? spring,
    SegmentContentLayout layout = SegmentContentLayout.row,
    double? height,
  }) => host(
    SlidingSegmentedControl(
      segments: segments,
      selectedIndex: selected,
      onSegmentChanged: onChanged ?? (_) {},
      onSegmentReselected: onReselected,
      separatorColor: separatorColor,
      indicatorGradient: gradient,
      spring: spring,
      contentLayout: layout,
      height: height,
    ),
  );

  ShapeDecoration fill(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find.descendant(
                  of: indicator,
                  matching: find.byType(DecoratedBox),
                ),
              )
              .decoration
          as ShapeDecoration;

  group('SegmentedFormField', () {
    testWidgets('validates, saves, reports and resets', (tester) async {
      final form = GlobalKey<FormState>();
      final changed = <int>[];
      int? saved;
      await tester.pumpWidget(
        host(
          Form(
            key: form,
            child: SegmentedFormField(
              segments: ab,
              validator: (i) => i == 0 ? 'Pick B' : null,
              onSaved: (i) => saved = i,
              onChanged: changed.add,
            ),
          ),
        ),
      );

      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Pick B'), findsOneWidget);

      await tester.tap(seg(1));
      await tester.pumpAndSettle();
      expect(changed, [1]);
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saved, 1);

      form.currentState!.reset();
      await tester.pumpAndSettle();
      form.currentState!.save();
      expect(saved, 0);
    });

    testWidgets('ignores taps when disabled', (tester) async {
      final changed = <int>[];
      await tester.pumpWidget(
        host(
          SegmentedFormField(
            segments: ab,
            enabled: false,
            onChanged: changed.add,
          ),
        ),
      );

      await tester.tap(seg(1));
      expect(changed, isEmpty);
    });
  });

  testWidgets('onSegmentReselected fires for the selected segment only', (
    tester,
  ) async {
    final again = <int>[];
    final changed = <int>[];
    await tester.pumpWidget(
      control(onReselected: again.add, onChanged: changed.add),
    );

    await tester.tap(seg(0));
    await tester.tap(seg(1));
    await tester.pumpAndSettle();

    expect(again, [0]);
    expect(changed, [1]);
  });

  testWidgets('separators fade out beside the indicator', (tester) async {
    const three = [
      Segment(label: 'A'),
      Segment(label: 'B'),
      Segment(label: 'C'),
    ];
    await tester.pumpWidget(
      control(segments: three, separatorColor: const Color(0xFF000000)),
    );
    final track = tester.renderObject<RenderSegmentedTrack>(
      find.byType(SegmentedTrack),
    );

    expect(track.separatorColor, const Color(0xFF000000));
    expect(track.separatorOpacity(0), 0);
    expect(track.separatorOpacity(1), 1);
    expect(track, paints..rect(color: const Color(0xFF000000)));

    track.position = 0.25;
    expect(track.separatorOpacity(0), 0);
    expect(track.separatorOpacity(1), 0.75);
  });

  testWidgets('no separators are painted by default', (tester) async {
    await tester.pumpWidget(control());

    expect(find.byType(SegmentedTrack), isNot(paints..rect()));
  });

  testWidgets('indicatorGradient fills the indicator', (tester) async {
    const gradient = LinearGradient(colors: [Colors.red, Colors.blue]);
    await tester.pumpWidget(control(gradient: gradient));

    expect(fill(tester).gradient, gradient);
    expect(fill(tester).color, isNull);
  });

  testWidgets('spring moves the indicator and settles on the segment', (
    tester,
  ) async {
    const spring = SpringDescription(mass: 1, stiffness: 300, damping: 20);
    await tester.pumpWidget(control(spring: spring));
    final start = tester.getTopLeft(indicator).dx;
    final width = tester.getSize(indicator).width;

    await tester.pumpWidget(control(spring: spring, selected: 1));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getTopLeft(indicator).dx, greaterThan(start));

    await tester.pumpAndSettle();
    expect(tester.getTopLeft(indicator).dx, start + width);
  });

  testWidgets('stacked layout puts the icon above the label', (tester) async {
    await tester.pumpWidget(
      control(
        segments: const [Segment(label: 'A', icon: Icons.add)],
        layout: SegmentContentLayout.stacked,
        height: 60,
      ),
    );

    expect(
      tester.getCenter(find.byIcon(Icons.add)).dy,
      lessThan(tester.getCenter(find.text('A')).dy),
    );
    expect(
      tester.getCenter(find.byIcon(Icons.add)).dx,
      tester.getCenter(find.text('A')).dx,
    );
  });

  testWidgets('per-segment colours tint the label and the indicator', (
    tester,
  ) async {
    const segments = [
      Segment(
        label: 'A',
        selectedColor: Colors.green,
        indicatorColor: Color(0xFF000000),
      ),
      Segment(label: 'B', indicatorColor: Color(0xFFFFFFFF)),
    ];
    await tester.pumpWidget(control(segments: segments));

    expect(tester.widget<Text>(find.text('A')).style!.color, Colors.green);
    expect(fill(tester).color, const Color(0xFF000000));

    await tester.pumpWidget(control(segments: segments, selected: 1));
    await tester.pumpAndSettle();
    expect(fill(tester).color, const Color(0xFFFFFFFF));
  });

  test('new Segment colours take part in equality and copyWith', () {
    const a = Segment(label: 'A', selectedColor: Colors.red);

    expect(a.copyWith(), a);
    expect(a.copyWith(indicatorColor: Colors.blue), isNot(a));
    expect(a, isNot(const Segment(label: 'A')));
  });

  group('SegmentedBody.maintainState', () {
    Widget body({required bool maintain}) => host(
      SegmentedBody(
        maintainState: maintain,
        pages: [
          SegmentPage.of(label: 'A', child: const _Counter()),
          SegmentPage.of(label: 'B', child: const Text('other')),
        ],
      ),
    );

    Future<void> roundTrip(WidgetTester tester) async {
      await tester.tap(find.byType(TextButton));
      await tester.pump();
      await tester.tap(seg(1));
      await tester.pumpAndSettle();
      expect(find.text('other'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
      await tester.tap(seg(0));
      await tester.pumpAndSettle();
    }

    testWidgets('keeps a page state across selections', (tester) async {
      await tester.pumpWidget(body(maintain: true));
      expect(find.text('other'), findsNothing);

      await roundTrip(tester);

      expect(find.text('count 1'), findsOneWidget);
    });

    testWidgets('is off by default', (tester) async {
      await tester.pumpWidget(body(maintain: false));

      await roundTrip(tester);

      expect(find.text('count 0'), findsOneWidget);
    });
  });

  testWidgets('MultiSegmentedControl keeps within min and max selection', (
    tester,
  ) async {
    var selected = {0};
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => MultiSegmentedControl(
            segments: const [
              Segment(label: 'A'),
              Segment(label: 'B'),
              Segment(label: 'C'),
            ],
            selected: selected,
            minSelected: 1,
            maxSelected: 2,
            onChanged: (next) => setState(() => selected = next),
          ),
        ),
      ),
    );

    await tester.tap(find.text('A'));
    expect(selected, {0});
    await tester.tap(find.text('B'));
    await tester.pump();
    await tester.tap(find.text('C'));
    await tester.pump();
    expect(selected, {0, 1});
  });

  testWidgets('fadeEdges follows the scroll position', (tester) async {
    Widget scrolling(TextDirection direction) => host(
      Directionality(
        textDirection: direction,
        child: SlidingSegmentedControl(
          segments: [for (var i = 0; i < 12; i++) Segment(label: 'Segment $i')],
          selectedIndex: 0,
          onSegmentChanged: (_) {},
          sizing: SegmentSizing.scrollable,
          fadeEdges: true,
        ),
      ),
    );
    EdgeFadeState state() => tester.state(find.byType(EdgeFade));

    await tester.pumpWidget(scrolling(TextDirection.ltr));
    await tester.pumpAndSettle();
    expect((state().fadeStart, state().fadeEnd), (false, true));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-3000, 0),
    );
    await tester.pumpAndSettle();
    expect((state().fadeStart, state().fadeEnd), (true, false));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(scrolling(TextDirection.rtl));
    await tester.pumpAndSettle();
    expect((state().fadeStart, state().fadeEnd), (true, false));
  });
}
