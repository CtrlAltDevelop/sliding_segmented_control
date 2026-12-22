import 'package:flutter/widgets.dart';

/// A page of a `SegmentedBody` that stays built while another is selected.
///
/// Not exported.
class MaintainedPage extends StatefulWidget {
  const MaintainedPage({
    super.key,
    required this.active,
    required this.animateIn,
    required this.duration,
    required this.transitionBuilder,
    required this.child,
  });

  final bool active;

  /// Whether the page animates in when first built.
  final bool animateIn;
  final Duration duration;
  final Widget Function(Widget child, Animation<double> animation)
  transitionBuilder;
  final Widget child;

  @override
  State<MaintainedPage> createState() => _MaintainedPageState();
}

class _MaintainedPageState extends State<MaintainedPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.animateIn ? 0 : 1,
  )..addStatusListener((_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(MaintainedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.active != oldWidget.active) {
      widget.active ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: !widget.active && _controller.isDismissed,
    child: TickerMode(
      enabled: widget.active,
      child: IgnorePointer(
        ignoring: !widget.active,
        child: ExcludeFocus(
          excluding: !widget.active,
          child: ExcludeSemantics(
            excluding: !widget.active,
            child: widget.transitionBuilder(widget.child, _controller),
          ),
        ),
      ),
    ),
  );
}
