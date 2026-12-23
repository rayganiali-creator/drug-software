import 'package:flutter/material.dart';

/// Labels stay above long values, errors and the floating keyboard.
class FieldFrame extends StatelessWidget {
  const FieldFrame({
    super.key,
    required this.label,
    required this.child,
    this.note,
    this.active = false,
  });
  final String label;
  final String? note;
  final bool active;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 0, 2, 7),
            child: AnimatedDefaultTextStyle(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 145),
              style: theme.textTheme.titleSmall!.copyWith(
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: active ? scheme.primary : scheme.onSurface,
              ),
              child: Text(label, textAlign: TextAlign.start),
            ),
          ),
        ),
        Semantics(label: label, child: child),
        if (note != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(3, 6, 3, 0),
            child: Text(
              note!,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.55,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
