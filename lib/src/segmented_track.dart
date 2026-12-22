// ignore_for_file: prefer_initializing_formals
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'segment_sizing.dart';

/// Lays the segments out across the track and places the indicator behind
/// whichever one — or whichever point between two of them — [position] names.
///
/// The first child is the indicator; the rest are the segments, in logical
/// order. Sizing follows [sizing]: equal shares of the track, or each
/// segment's own width.
///
/// Layout has to know every segment's width before it can place the
/// indicator, which a [Stack] of independently-positioned children cannot do
/// and a [MultiChildLayoutDelegate] cannot size itself from. Hence a render
/// object: one pass measures the segments, sizes the track from them, and
/// interpolates the indicator's rect between the two segments [position] sits
/// between.
class SegmentedTrack extends MultiChildRenderObjectWidget {
  SegmentedTrack({
    super.key,
    required this.position,
    required this.sizing,
    required this.textDirection,
    required Widget indicator,
    required List<Widget> segments,
    this.axis = Axis.horizontal,
    this.flexes,
    this.minSegmentExtent = 0,
    this.separatorColor,
  }) : super(
         // Each segment is its own layer, so a moving indicator does not
         // repaint them.
         children: [
           indicator,
           for (final segment in segments) RepaintBoundary(child: segment),
         ],
       );

  /// Where the indicator sits, as a continuous index into the segments: `1.0`
  /// is centred on the second segment, `1.5` halfway to the third.
  final double position;

  /// How the segments share the width.
  final SegmentSizing sizing;

  /// Which way the segments run.
  final TextDirection textDirection;

  /// The main axis: horizontal for a row of segments, vertical for a column.
  final Axis axis;

  /// Relative share of each segment under [SegmentSizing.equal]. Null means
  /// every segment takes the same share.
  final List<double>? flexes;

  /// The least main-axis extent of a segment when [axis] is vertical, where
  /// the track has no fixed height to share out.
  final double minSegmentExtent;

  /// Colour of the hairlines between segments, or null for none.
  final Color? separatorColor;

  @override
  RenderSegmentedTrack createRenderObject(BuildContext context) =>
      RenderSegmentedTrack(
        position: position,
        sizing: sizing,
        textDirection: textDirection,
        axis: axis,
        flexes: flexes,
        minSegmentExtent: minSegmentExtent,
        separatorColor: separatorColor,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSegmentedTrack renderObject,
  ) {
    renderObject
      ..position = position
      ..sizing = sizing
      ..textDirection = textDirection
      ..axis = axis
      ..flexes = flexes
      ..minSegmentExtent = minSegmentExtent
      ..separatorColor = separatorColor;
  }
}

/// Parent data for the track's children: just where each one was placed.
class SegmentedTrackParentData extends ContainerBoxParentData<RenderBox> {}

/// The render object behind [SegmentedTrack].
///
/// Segment measurements are cached: a change of [position] alone — which is
/// every frame of the indicator's slide — only re-places the indicator, and
/// the segments are laid out again only when their constraints, their own
/// size or the track's configuration change.
class RenderSegmentedTrack extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, SegmentedTrackParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, SegmentedTrackParentData> {
  RenderSegmentedTrack({
    required double position,
    required SegmentSizing sizing,
    required TextDirection textDirection,
    Axis axis = Axis.horizontal,
    List<double>? flexes,
    double minSegmentExtent = 0,
    Color? separatorColor,
  }) // Named parameters cannot be private, so these cannot be initialising
    // formals.
    : _position = position,
       _sizing = sizing,
       _textDirection = textDirection,
       _axis = axis,
       _flexes = flexes,
       _minSegmentExtent = minSegmentExtent,
       _separatorColor = separatorColor;

  Color? _separatorColor;
  Color? get separatorColor => _separatorColor;
  set separatorColor(Color? value) {
    if (_separatorColor == value) return;
    _separatorColor = value;
    super.markNeedsPaint();
  }

  double _position;
  double get position => _position;
  set position(double value) {
    if (_position == value) return;
    _position = value;
    // The indicator moves; the segments stay as they are.
    _moveIndicator();
  }

  /// Repaints alone when the indicator only has to move, and relays it out
  /// when it also has to change size.
  void _moveIndicator() {
    final indicator = firstChild;
    if (!_segmentsDirty && indicator != null && indicator.hasSize) {
      final (start, extent) = _indicatorSpan();
      final current = _vertical ? indicator.size.height : indicator.size.width;
      if (extent == current) {
        _placeIndicator(indicator, start);
        markNeedsPaint();
        return;
      }
    }
    super.markNeedsLayout();
  }

  SegmentSizing _sizing;
  SegmentSizing get sizing => _sizing;
  set sizing(SegmentSizing value) {
    if (_sizing == value) return;
    _sizing = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  Axis _axis;
  Axis get axis => _axis;
  set axis(Axis value) {
    if (_axis == value) return;
    _axis = value;
    markNeedsLayout();
  }

  List<double>? _flexes;
  List<double>? get flexes => _flexes;
  set flexes(List<double>? value) {
    if (listEquals(_flexes, value)) return;
    _flexes = value;
    markNeedsLayout();
  }

  double _minSegmentExtent;
  double get minSegmentExtent => _minSegmentExtent;
  set minSegmentExtent(double value) {
    if (_minSegmentExtent == value) return;
    _minSegmentExtent = value;
    markNeedsLayout();
  }

  /// How many times the segments have been measured and laid out, as opposed
  /// to only the indicator being moved.
  @visibleForTesting
  int segmentLayoutCount = 0;

  /// Whether the cached segment layout is stale. Set by anything that can
  /// change it; cleared once the segments have been laid out again.
  bool _segmentsDirty = true;
  BoxConstraints? _cachedConstraints;

  @override
  void markNeedsLayout() {
    _segmentsDirty = true;
    super.markNeedsLayout();
  }

  /// The start edge of each segment along the main axis, in this box's
  /// coordinates (the visual left, for a horizontal track).
  List<double> get segmentLefts => List.unmodifiable(_starts);
  final List<double> _starts = [];

  /// The main-axis extent of each segment (its width, when horizontal), in
  /// the same order as [segmentLefts].
  List<double> get segmentWidths => List.unmodifiable(_extents);
  final List<double> _extents = [];

  /// How many segments the track holds — every child but the indicator.
  int get segmentCount => math.max(childCount - 1, 0);

  bool get _vertical => axis == Axis.vertical;
  bool get _rtl => !_vertical && textDirection == TextDirection.rtl;

  double _flexOf(int i) {
    final list = _flexes;
    return list != null && i < list.length ? list[i] : 1;
  }

  double get _flexSum {
    var sum = 0.0;
    for (var i = 0; i < segmentCount; i++) {
      sum += _flexOf(i);
    }
    return sum;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! SegmentedTrackParentData) {
      child.parentData = SegmentedTrackParentData();
    }
  }

  /// The segments, in logical order. The indicator is the first child.
  Iterable<RenderBox> get _segments sync* {
    var child = firstChild == null ? null : childAfter(firstChild!);
    while (child != null) {
      yield child;
      child = childAfter(child);
    }
  }

  // --- Intrinsics ----------------------------------------------------------

  @override
  double computeMinIntrinsicWidth(double height) =>
      _intrinsicWidth(height, min: true);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _intrinsicWidth(height, min: false);

  double _intrinsicWidth(double height, {required bool min}) {
    var total = 0.0;
    var widest = 0.0;
    var widestShare = 0.0;
    var i = 0;
    for (final segment in _segments) {
      final width = min
          ? segment.getMinIntrinsicWidth(height)
          : segment.getMaxIntrinsicWidth(height);
      total += width;
      widest = math.max(widest, width);
      // Equal shares are sized by the segment that needs the most per flex.
      widestShare = math.max(widestShare, width / _flexOf(i));
      i++;
    }
    // A vertical track is as wide as its widest segment.
    if (_vertical) return widest;
    return sizing == SegmentSizing.equal ? widestShare * _flexSum : total;
  }

  @override
  double computeMinIntrinsicHeight(double width) => _intrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _intrinsicHeight(width);

  double _intrinsicHeight(double width) {
    if (_vertical) {
      return _verticalMainExtents(width).fold(0.0, (sum, h) => sum + h);
    }
    var tallest = 0.0;
    for (final segment in _segments) {
      tallest = math.max(tallest, segment.getMaxIntrinsicHeight(width));
    }
    return tallest;
  }

  // --- Vertical sizing -----------------------------------------------------

  /// Each segment's height in a vertical track, for a track [cross] wide and
  /// before any squeezing to fit a bounded height.
  List<double> _verticalMainExtents(double cross) {
    final natural = [
      for (final segment in _segments)
        math.max(minSegmentExtent, segment.getMaxIntrinsicHeight(cross)),
    ];
    if (sizing != SegmentSizing.equal) return natural;
    final unit = natural.fold<double>(0, (m, h) => math.max(m, h));
    return [for (var i = 0; i < natural.length; i++) unit * _flexOf(i)];
  }

  double _verticalCross(BoxConstraints constraints) {
    if (constraints.hasTightWidth) return constraints.maxWidth;
    var widest = 0.0;
    for (final segment in _segments) {
      widest = math.max(widest, segment.getMaxIntrinsicWidth(double.infinity));
    }
    return constraints.constrainWidth(widest);
  }

  /// Fits [extents] to a bounded main-axis [constraints]: squeezed
  /// proportionally when too long, stretched to a tight height.
  List<double> _fitVertical(List<double> extents, BoxConstraints constraints) {
    final total = extents.fold(0.0, (sum, h) => sum + h);
    if (total == 0 || !constraints.hasBoundedHeight) return extents;
    final target = constraints.hasTightHeight || total > constraints.maxHeight
        ? constraints.maxHeight
        : total;
    final scale = target / total;
    return [for (final h in extents) h * scale];
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    if (segmentCount == 0) return constraints.smallest;

    if (_vertical) {
      final cross = _verticalCross(constraints);
      final extents = _fitVertical(_verticalMainExtents(cross), constraints);
      return Size(
        cross,
        constraints.constrainHeight(extents.fold(0.0, (sum, h) => sum + h)),
      );
    }

    final height = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : _intrinsicHeight(constraints.maxWidth);

    // Mirrors performLayout, measuring instead of laying out.
    double total;
    if (sizing == SegmentSizing.equal) {
      total = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : _intrinsicWidth(height, min: false);
    } else {
      total = 0;
      for (final segment in _segments) {
        total += segment
            .getDryLayout(
              BoxConstraints(
                maxWidth: constraints.maxWidth,
                minHeight: height,
                maxHeight: height,
              ),
            )
            .width;
      }
      if (constraints.hasBoundedWidth && total > constraints.maxWidth) {
        total = constraints.maxWidth;
      }
    }
    return Size(
      constraints.constrainWidth(total),
      constraints.constrainHeight(height),
    );
  }

  // --- Layout --------------------------------------------------------------

  @override
  void performLayout() {
    if (segmentCount == 0) {
      _starts.clear();
      _extents.clear();
      size = constraints.smallest;
      return;
    }

    if (_segmentsDirty || constraints != _cachedConstraints) {
      _layoutSegments();
      _cachedConstraints = constraints;
      _segmentsDirty = false;
    }
    _layoutIndicator();
  }

  /// Measures and places every segment, and records their extents.
  void _layoutSegments() {
    segmentLayoutCount++;
    _starts.clear();
    _extents.clear();

    final extents = _vertical ? _layoutVertical() : _layoutHorizontal();

    // Place each segment, mapping logical order onto visual position so that
    // a right-to-left track runs the other way.
    final mainSize = _vertical ? size.height : size.width;
    var at = 0.0;
    var i = 0;
    for (final segment in _segments) {
      final start = _rtl ? mainSize - at - extents[i] : at;
      (segment.parentData! as SegmentedTrackParentData).offset = _vertical
          ? Offset(0, start)
          : Offset(start, 0);
      _starts.add(start);
      _extents.add(extents[i]);
      at += extents[i];
      i++;
    }
  }

  List<double> _layoutVertical() {
    final cross = _verticalCross(constraints);
    final extents = _fitVertical(_verticalMainExtents(cross), constraints);
    for (final entry in _segments.indexed) {
      entry.$2.layout(
        BoxConstraints.tightFor(width: cross, height: extents[entry.$1]),
        parentUsesSize: true,
      );
    }
    size = Size(
      cross,
      constraints.constrainHeight(extents.fold(0.0, (sum, h) => sum + h)),
    );
    return extents;
  }

  List<double> _layoutHorizontal() {
    final height = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : _intrinsicHeight(constraints.maxWidth);

    final widths = <double>[];
    if (sizing == SegmentSizing.equal) {
      // An unbounded width has no equal share to hand out, so fall back to
      // the widest segment's intrinsic width.
      final total = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : _intrinsicWidth(height, min: false);
      final sum = _flexSum;
      var i = 0;
      for (final segment in _segments) {
        final each = total * _flexOf(i) / sum;
        segment.layout(
          BoxConstraints.tightFor(width: each, height: height),
          parentUsesSize: true,
        );
        widths.add(each);
        i++;
      }
    } else {
      for (final segment in _segments) {
        segment.layout(
          BoxConstraints(
            maxWidth: constraints.maxWidth,
            minHeight: height,
            maxHeight: height,
          ),
          parentUsesSize: true,
        );
        widths.add(segment.size.width);
      }
      final total = widths.fold(0.0, (sum, width) => sum + width);
      // Content that does not fit is squeezed proportionally rather than
      // overflowing — a scrollable track is given unbounded width, so it
      // never reaches here.
      if (constraints.hasBoundedWidth && total > constraints.maxWidth) {
        final scale = constraints.maxWidth / total;
        var i = 0;
        for (final segment in _segments) {
          widths[i] *= scale;
          segment.layout(
            BoxConstraints.tightFor(width: widths[i], height: height),
            parentUsesSize: true,
          );
          i++;
        }
      }
    }

    final width = constraints.constrainWidth(
      widths.fold(0.0, (sum, each) => sum + each),
    );
    size = Size(width, constraints.constrainHeight(height));
    return widths;
  }

  /// Sizes and places the indicator on the rect [position] names, which for a
  /// fractional position is the lerp of the two segments it sits between.
  void _layoutIndicator() {
    final indicator = firstChild;
    if (indicator == null) return;

    final (start, extent) = _indicatorSpan();

    indicator.layout(
      _vertical
          ? BoxConstraints.tightFor(width: size.width, height: extent)
          : BoxConstraints.tightFor(width: extent, height: size.height),
      parentUsesSize: true,
    );
    _placeIndicator(indicator, start);
  }

  /// The indicator's start edge and main-axis extent at [position].
  (double, double) _indicatorSpan() {
    final clamped = position.clamp(0, segmentCount - 1).toDouble();
    final low = clamped.floor();
    final high = math.min(low + 1, segmentCount - 1);
    final t = clamped - low;
    return (
      _lerp(_starts[low], _starts[high], t),
      _lerp(_extents[low], _extents[high], t),
    );
  }

  void _placeIndicator(RenderBox indicator, double start) {
    (indicator.parentData! as SegmentedTrackParentData).offset = _vertical
        ? Offset(0, start)
        : Offset(start, 0);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// The centre, along the main axis, of the segment — or point between
  /// segments — at [position].
  double centerForPosition(double position) {
    if (_extents.isEmpty) return 0;
    final clamped = position.clamp(0, segmentCount - 1).toDouble();
    final low = clamped.floor();
    final high = math.min(low + 1, segmentCount - 1);
    final t = clamped - low;
    return _lerp(
      _starts[low] + _extents[low] / 2,
      _starts[high] + _extents[high] / 2,
      t,
    );
  }

  /// The continuous position whose centre falls on main-axis coordinate [x],
  /// the inverse of [centerForPosition]. Used to make the indicator follow a
  /// drag.
  double positionForCenter(double x) {
    if (segmentCount < 2) return 0;
    final centers = [
      for (var i = 0; i < segmentCount; i++) _starts[i] + _extents[i] / 2,
    ];
    // Centres ascend left-to-right and descend right-to-left; bracketing by
    // sign works either way round.
    for (var i = 0; i < segmentCount - 1; i++) {
      final a = centers[i];
      final b = centers[i + 1];
      if ((x - a) * (x - b) <= 0 && a != b) return i + (x - a) / (b - a);
    }
    return (x - centers.first).abs() <= (x - centers.last).abs()
        ? 0
        : segmentCount - 1;
  }

  /// The index of the segment under main-axis coordinate [x], for a tap or
  /// the end of a drag.
  int indexForOffset(double x) =>
      positionForCenter(x).round().clamp(0, math.max(segmentCount - 1, 0));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  /// How opaque the separator after segment [i] is: hidden beside the
  /// indicator, fading back in as the indicator moves away.
  @visibleForTesting
  double separatorOpacity(int i) =>
      ((position - (i + 0.5)).abs() - 0.5).clamp(0.0, 1.0);

  @override
  void paint(PaintingContext context, Offset offset) {
    final color = separatorColor;
    if (color != null) _paintSeparators(context.canvas, offset, color);
    defaultPaint(context, offset);
  }

  void _paintSeparators(Canvas canvas, Offset offset, Color color) {
    final cross = _vertical ? size.width : size.height;
    for (var i = 0; i < _extents.length - 1; i++) {
      final opacity = separatorOpacity(i);
      if (opacity == 0) continue;
      final edge = _rtl ? _starts[i] : _starts[i] + _extents[i];
      final paint = Paint()..color = color.withValues(alpha: color.a * opacity);
      canvas.drawRect(
        _vertical
            ? Rect.fromLTWH(cross / 4, edge - 0.5, cross / 2, 1).shift(offset)
            : Rect.fromLTWH(edge - 0.5, cross / 4, 1, cross / 2).shift(offset),
        paint,
      );
    }
  }
}
