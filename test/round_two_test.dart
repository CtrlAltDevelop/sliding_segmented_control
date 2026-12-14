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
  }) => host(
    SlidingSegmentedControl(
      segments: segments,
      selectedIndex: selected,
      onSegmentChanged: onChanged ?? (_) {},
      height: height,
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
}
