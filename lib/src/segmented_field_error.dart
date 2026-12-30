import 'package:material_ui/material_ui.dart';

/// A form field's control with its error message underneath.
///
/// Shared by the form fields; not exported.
class SegmentedFieldError extends StatelessWidget {
  const SegmentedFieldError({
    super.key,
    required this.errorText,
    required this.child,
  });

  final String? errorText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final error = errorText;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        child,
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
  }
}
