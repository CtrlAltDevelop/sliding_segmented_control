import 'package:flutter/widgets.dart';

/// Fades the ends of a scroll view that has more content past them.
///
/// Used by a scrollable control; not exported.
class EdgeFade extends StatefulWidget {
  const EdgeFade({super.key, required this.child});

  /// The length of each faded end, in logical pixels.
  static const double length = 24;

  /// The scroll view.
  final Widget child;

  @override
  State<EdgeFade> createState() => EdgeFadeState();
}

class EdgeFadeState extends State<EdgeFade> {
  /// Whether content continues past the left (or top) edge.
  bool fadeStart = false;

  /// Whether content continues past the right (or bottom) edge.
  bool fadeEnd = false;

  Axis _axis = Axis.horizontal;

  bool _update(ScrollMetrics metrics) {
    final reversed =
        metrics.axisDirection == AxisDirection.left ||
        metrics.axisDirection == AxisDirection.up;
    final before = metrics.extentBefore > 0.5;
    final after = metrics.extentAfter > 0.5;
    final start = reversed ? after : before;
    final end = reversed ? before : after;
    if (start != fadeStart || end != fadeEnd || metrics.axis != _axis) {
      setState(() {
        fadeStart = start;
        fadeEnd = end;
        _axis = metrics.axis;
      });
    }
    return false;
  }

  Shader _shader(Rect bounds) {
    final horizontal = _axis == Axis.horizontal;
    final extent = horizontal ? bounds.width : bounds.height;
    final stop = extent <= 0 ? 0.0 : (EdgeFade.length / extent).clamp(0.0, 0.5);
    const opaque = Color(0xFFFFFFFF);
    const clear = Color(0x00FFFFFF);
    return LinearGradient(
      begin: horizontal ? Alignment.centerLeft : Alignment.topCenter,
      end: horizontal ? Alignment.centerRight : Alignment.bottomCenter,
      colors: [
        fadeStart ? clear : opaque,
        opaque,
        opaque,
        fadeEnd ? clear : opaque,
      ],
      stops: [0, stop, 1 - stop, 1],
    ).createShader(bounds);
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _update(n.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) => _update(n.metrics),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: _shader,
            child: widget.child,
          ),
        ),
      );
}
