import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'segment.dart';
import 'segment_content.dart';
import 'segmented_control_theme.dart';
import 'sliding_segmented_control.dart';

/// Moves the selection one segment towards the start or the end.
class _MoveSelectionIntent extends Intent {
  const _MoveSelectionIntent(this.delta);
  final int delta;
}

/// Selects the segment at [index], from a number key.
class _SelectIntent extends Intent {
  const _SelectIntent(this.index);
  final int index;
}

/// Moves the selection to the first or last segment.
class _MoveToEndIntent extends Intent {
  const _MoveToEndIntent({required this.start});
  final bool start;
}

/// One segment: its content, its interaction states, and its semantics.
///
/// Used by the sliding control; not exported.
class SegmentTile extends StatelessWidget {
  const SegmentTile({
    super.key,
    required this.index,
    required this.segment,
    required this.theme,
    required this.textTheme,
    required this.contentLayout,
    required this.focusNode,
    required this.selected,
    required this.enabled,
    required this.hovered,
    required this.focused,
    required this.autofocus,
    required this.onHover,
    required this.onFocus,
    required this.axis,
    required this.onTap,
    required this.onDisabledTap,
    required this.onLongPress,
    required this.onMove,
    required this.onMoveToEnd,
    required this.onNumber,
    required this.builder,
  });

  final int index;
  final Segment segment;
  final SegmentedControlTheme theme;
  final TextTheme textTheme;
  final SegmentContentLayout contentLayout;
  final FocusNode focusNode;
  final bool selected;
  final bool enabled;
  final bool hovered;
  final bool focused;
  final bool autofocus;
  final ValueChanged<bool> onHover;
  final ValueChanged<bool> onFocus;
  final Axis axis;
  final VoidCallback onTap;
  final VoidCallback? onDisabledTap;
  final VoidCallback? onLongPress;
  final ValueChanged<int> onMove;
  final void Function({required bool start}) onMoveToEnd;

  /// Called with the index named by a number key, or null to ignore them.
  final ValueChanged<int>? onNumber;
  final SegmentBuilder? builder;

  static const List<List<LogicalKeyboardKey>> _numberKeys = [
    [LogicalKeyboardKey.digit1, LogicalKeyboardKey.numpad1],
    [LogicalKeyboardKey.digit2, LogicalKeyboardKey.numpad2],
    [LogicalKeyboardKey.digit3, LogicalKeyboardKey.numpad3],
    [LogicalKeyboardKey.digit4, LogicalKeyboardKey.numpad4],
    [LogicalKeyboardKey.digit5, LogicalKeyboardKey.numpad5],
    [LogicalKeyboardKey.digit6, LogicalKeyboardKey.numpad6],
    [LogicalKeyboardKey.digit7, LogicalKeyboardKey.numpad7],
    [LogicalKeyboardKey.digit8, LogicalKeyboardKey.numpad8],
    [LogicalKeyboardKey.digit9, LogicalKeyboardKey.numpad9],
  ];

  static final Map<ShortcutActivator, Intent> _numberShortcuts = {
    for (var i = 0; i < _numberKeys.length; i++)
      for (final key in _numberKeys[i]) SingleActivator(key): _SelectIntent(i),
  };

  static const Map<ShortcutActivator, Intent> _ends = {
    SingleActivator(LogicalKeyboardKey.home): _MoveToEndIntent(start: true),
    SingleActivator(LogicalKeyboardKey.end): _MoveToEndIntent(start: false),
  };

  static const Map<ShortcutActivator, Intent> _horizontalShortcuts = {
    SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveSelectionIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowRight): _MoveSelectionIntent(1),
    ..._ends,
  };

  static const Map<ShortcutActivator, Intent> _verticalShortcuts = {
    SingleActivator(LogicalKeyboardKey.arrowUp): _MoveSelectionIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowDown): _MoveSelectionIntent(1),
    ..._ends,
  };

  @override
  Widget build(BuildContext context) {
    final palette = theme.copyWith(selectedLabelColor: segment.selectedColor);
    final color = palette.colorFor(selected: selected, enabled: enabled);
    final style = palette.resolvedLabelStyle(
      textTheme,
      selected: selected,
      enabled: enabled,
    );

    Widget content = SegmentContent(
      segment: segment,
      theme: theme,
      style: style,
      color: color,
      selected: selected,
      layout: contentLayout,
    );

    final build = builder;
    if (build != null) content = build(context, index, selected, content);

    content = Padding(
      padding: theme.segmentPadding,
      child: Align(widthFactor: 1, heightFactor: 1, child: content),
    );

    // The overlay and the focus ring sit over the indicator but under the
    // label, so a focused segment reads without washing its own text out.
    final overlay = theme.overlayFor(hovered: hovered, focused: focused);
    // Always in the tree: adding it only when highlighted would recreate the
    // content's state on every hover.
    content = DecoratedBox(
      decoration: ShapeDecoration(
        color: overlay,
        shape: focused && theme.focusOutlineWidth > 0
            ? theme.resolvedFocusOutlineShape
            : theme.resolvedIndicatorShape,
      ),
      child: content,
    );

    if (segment.tooltip != null) {
      content = Tooltip(message: segment.tooltip!, child: content);
    }

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: segment.semanticLabel ?? segment.label,
      // The subtitle is visible text, so it is read out too.
      hint: segment.semanticLabel == null ? segment.subtitle : null,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: FocusableActionDetector(
        enabled: enabled,
        autofocus: autofocus,
        focusNode: focusNode,
        descendantsAreFocusable: false,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: onHover,
        onShowFocusHighlight: onFocus,
        shortcuts: {
          ...axis == Axis.vertical ? _verticalShortcuts : _horizontalShortcuts,
          if (onNumber != null) ..._numberShortcuts,
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onTap();
              return null;
            },
          ),
          // What Enter sends on the web.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              onTap();
              return null;
            },
          ),
          _MoveSelectionIntent: CallbackAction<_MoveSelectionIntent>(
            onInvoke: (intent) {
              onMove(intent.delta);
              return null;
            },
          ),
          _SelectIntent: CallbackAction<_SelectIntent>(
            onInvoke: (intent) {
              onNumber?.call(intent.index);
              return null;
            },
          ),
          _MoveToEndIntent: CallbackAction<_MoveToEndIntent>(
            onInvoke: (intent) {
              onMoveToEnd(start: intent.start);
              return null;
            },
          ),
        },
        child: GestureDetector(
          key: SlidingSegmentedControl.segmentKey(index),
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : onDisabledTap,
          onLongPress: enabled ? onLongPress : null,
          child: content,
        ),
      ),
    );
  }
}
