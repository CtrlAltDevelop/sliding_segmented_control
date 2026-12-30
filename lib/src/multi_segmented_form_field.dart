import 'package:material_ui/material_ui.dart';

import 'multi_segmented_control.dart';
import 'segment.dart';
import 'segment_sizing.dart';
import 'segmented_field_error.dart';

/// A [MultiSegmentedControl] as a [Form] field: it keeps the selected indices,
/// takes part in `validate`, `save` and `reset`, and shows its error below.
///
/// ```dart
/// MultiSegmentedFormField(
///   segments: const [Segment(label: 'Email'), Segment(label: 'SMS')],
///   validator: (s) => s!.isEmpty ? 'Pick at least one' : null,
///   onSaved: (s) => channels = s!,
/// )
/// ```
class MultiSegmentedFormField extends FormField<Set<int>> {
  MultiSegmentedFormField({
    super.key,
    required List<Segment> segments,
    Set<int> initialValue = const {},
    ValueChanged<Set<int>>? onChanged,
    super.onSaved,
    super.validator,
    super.autovalidateMode,
    super.enabled,
    SegmentSizing sizing = SegmentSizing.equal,
    Axis axis = Axis.horizontal,
    int minSelected = 0,
    int? maxSelected,
    double? height,
  }) : super(
         initialValue: Set.unmodifiable(initialValue),
         builder: (field) => SegmentedFieldError(
           errorText: field.errorText,
           child: MultiSegmentedControl(
             segments: segments,
             selected: field.value!,
             onChanged: (next) {
               field.didChange(next);
               onChanged?.call(next);
             },
             enabled: enabled,
             sizing: sizing,
             axis: axis,
             minSelected: minSelected,
             maxSelected: maxSelected,
             height: height,
           ),
         ),
       );
}
