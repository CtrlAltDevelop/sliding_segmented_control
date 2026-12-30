import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sliding_segmented_control/sliding_segmented_control.dart';
import 'package:sliding_segmented_control/src/segmented_track.dart';

class _CountingPainter extends CustomPainter {
  _CountingPainter(this.onPaint);
  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  );

  testWidgets('sliding the indicator does not repaint the segments', (
    tester,
  ) async {
    var paints = 0;
    final segments = [
      for (final label in ['A', 'B', 'C'])
        Segment(
          label: label,
          child: CustomPaint(
            size: const Size(10, 10),
            painter: _CountingPainter(() => paints++),
          ),
        ),
    ];
    Widget control(int selected) => host(
      SlidingSegmentedControl(
        segments: segments,
        selectedIndex: selected,
        onSegmentChanged: (_) {},
      ),
    );

    await tester.pumpWidget(control(0));
    await tester.pumpWidget(control(2));
    paints = 0;
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }

    expect(paints, 0);
  });

  testWidgets('moving between equal segments repaints without relayout', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        SlidingSegmentedControl(
          segments: const [
            Segment(label: 'A'),
            Segment(label: 'B'),
          ],
          selectedIndex: 0,
          onSegmentChanged: (_) {},
        ),
      ),
    );
    final track = tester.renderObject<RenderSegmentedTrack>(
      find.byType(SegmentedTrack),
    );
    final indicator = find.byKey(SlidingSegmentedControl.indicatorKey);
    final start = tester.getTopLeft(indicator).dx;

    track.position = 0.5;

    expect(track.debugNeedsLayout, isFalse);
    expect(track.debugNeedsPaint, isTrue);
    expect(tester.getTopLeft(indicator).dx, greaterThan(start));
  });

  testWidgets('a frame of the slide reuses the segment widgets', (
    tester,
  ) async {
    Widget control(int selected) => host(
      SlidingSegmentedControl(
        segments: const [
          Segment(label: 'A'),
          Segment(label: 'B'),
        ],
        selectedIndex: selected,
        onSegmentChanged: (_) {},
      ),
    );
    List<Widget> boundaries() => tester
        .widget<SegmentedTrack>(find.byType(SegmentedTrack))
        .children
        .sublist(1);

    await tester.pumpWidget(control(0));
    await tester.pumpWidget(control(1));
    await tester.pump(const Duration(milliseconds: 40));
    final before = boundaries();
    await tester.pump(const Duration(milliseconds: 40));

    for (var i = 0; i < before.length; i++) {
      expect(identical(boundaries()[i], before[i]), isTrue);
    }
  });
}
