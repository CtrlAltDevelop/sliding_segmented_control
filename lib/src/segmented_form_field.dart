import 'package:material_ui/material_ui.dart';

import 'segment.dart';
import 'segment_sizing.dart';
import 'sliding_segmented_control.dart';

/// A [SlidingSegmentedControl] as a [Form] field: it keeps the selected index,
/// takes part in `validate`, `save` and `reset`, and shows its error below.
///
/// ```dart
/// SegmentedFormField(
///   segments: const [Segment(label: 'Choose'), Segment(label: 'Buy')],
///   validator: (i) => i == 0 ? 'Pick a side' : null,
///   onSaved: (i) => side = i,
/// )
/// ```
class SegmentedFormField extends FormField<int> {
  SegmentedFormField({
    super.key,
    required List<Segment> segments,
    int super.initialValue = 0,
    ValueChanged<int>? onChanged,
    super.onSaved,
    super.validator,
    super.autovalidateMode,
    super.enabled,
    super.restorationId,
    SegmentSizing sizing = SegmentSizing.equal,
    Axis axis = Axis.horizontal,
    double? height,
    String? semanticLabel,
  }) : assert(
         initialValue >= 0 && initialValue < segments.length,
         'initialValue must be a valid index into segments',
       ),
       super(
         builder: (field) {
           final error = field.errorText;
           final theme = Theme.of(field.context);
           return Column(
             mainAxisSize: MainAxisSize.min,
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               SlidingSegmentedControl(
                 segments: segments,
                 selectedIndex: field.value!.clamp(0, segments.length - 1),
                 onSegmentChanged: (i) {
                   field.didChange(i);
                   onChanged?.call(i);
                 },
                 enabled: enabled,
                 sizing: sizing,
                 axis: axis,
                 height: height,
                 semanticLabel: semanticLabel,
               ),
               if (error != null)
                 Semantics(
                   liveRegion: true,
                   child: Padding(
                     padding: const EdgeInsets.only(top: 6),
                     child: Text(
                       error,
                       style: theme.textTheme.bodySmall?.copyWith(
                         color: theme.colorScheme.error,
                       ),
                     ),
                   ),
                 ),
             ],
           );
         },
       );
}
