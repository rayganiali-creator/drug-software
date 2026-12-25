import '../ui/field_frame.dart';

import 'package:flutter/material.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';
import 'app_icon.dart';
import 'surface3d.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.error,
    this.controller,
    this.icon,
    this.onChanged,
    this.minLines = 1,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.raised = false,
    this.liftOnFocus = false,
  });
  final String? label;
  final String? hint;
  final String? error;
  final TextEditingController? controller;
  final String? icon;
  final ValueChanged<String>? onChanged;
  final int minLines;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool raised;
  final bool liftOnFocus;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus != _focused) {
        setState(() => _focused = _focus.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final date = widget.keyboardType == TextInputType.datetime;
    final multi = widget.maxLines > 1;
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      onChanged: widget.onChanged,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textDirection: date ? TextDirection.ltr : null,
      style: context.text.body.copyWith(
        fontSize: 16,
        height: multi ? 1.75 : 1.5,
        fontWeight: FontWeight.w500,
        fontFeatures: date ? const [FontFeature.tabularFigures()] : null,
      ),
      cursorColor: c.primary,
      decoration: InputDecoration(
        hintText: date || !multi ? widget.hint : null,
        hintTextDirection: date ? TextDirection.ltr : null,
        alignLabelWithHint: multi,
        errorText: widget.error,
        prefixIcon: widget.icon == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: Space.s3,
                  end: Space.s2,
                ),
                child: AppIcon(
                  widget.icon!,
                  size: IconSizes.sm,
                  color: _focused ? c.focusRing : c.textMuted,
                ),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: multi ? 16 : 13,
        ),
      ),
    );

    final surface = AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(
            color:
                (_focused
                        ? (widget.error == null ? c.primary : c.danger)
                        : Colors.transparent)
                    .withValues(alpha: _focused ? .11 : 0),
            blurRadius: 0,
            spreadRadius: _focused ? 3 : 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        shadowColor: c.primary.withValues(alpha: .22),
        elevation: widget.liftOnFocus && _focused
            ? 4
            : widget.raised
            ? 2
            : 0,
        child: Press3D(
          flat: true,
          radius: Radii.md,
          depth: 2,
          baseColor: c.surface,
          neon: _focused
              ? c.focusRing
              : (widget.error == null ? null : c.danger),
          neonStrength: 0.22,
          child: field,
        ),
      ),
    );
    if (widget.label == null) return surface;
    return FieldFrame(
      label: widget.label!,
      active: _focused,
      child: surface,
      note: date
          ? (Localizations.localeOf(context).languageCode == 'fa'
                ? 'تاریخ میلادی را به ترتیب سال، ماه و روز بنویسید.'
                : 'Use the Gregorian year, month and day.')
          : multi
          ? widget.hint
          : null,
    );
  }
}

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: label,
      child: AppTextField(
        controller: controller,
        hint: label,
        icon: 'search',
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
      ),
    );
  }
}

class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.liftOnFocus = false,
  });
  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  final bool liftOnFocus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FieldFrame(
      label: label,
      child: Focus(
        canRequestFocus: false,
        child: Builder(
          builder: (context) {
            final focused = liftOnFocus && Focus.of(context).hasFocus;
            return Material(
              color: Colors.transparent,
              elevation: focused ? 4 : 0,
              borderRadius: BorderRadius.circular(14),
              shadowColor: c.primary.withValues(alpha: .15),
              child: Press3D(
                flat: true,
                radius: Radii.md,
                depth: 3,
                baseColor: c.surface,
                neon: c.focusRing,
                neonStrength: 0.10,
                child: InputDecorator(
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: focused ? c.surfaceElevated : c.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: focused
                            ? c.primary
                            : Color.lerp(c.border, c.borderControl, .6)!,
                        width: focused ? 2 : 1,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: focused
                            ? c.primary
                            : Color.lerp(c.border, c.borderControl, .6)!,
                        width: focused ? 2 : 1,
                      ),
                    ),
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: Space.s3,
                      vertical: 3,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<T>(
                      value: value,
                      isExpanded: true,
                      dropdownColor: c.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      icon: AppIcon(
                        'chevronDown',
                        size: IconSizes.sm,
                        color: c.textMuted,
                      ),
                      style: context.text.body,
                      items: [
                        for (final e in items.entries)
                          DropdownMenuItem<T>(
                            value: e.key,
                            child: Text(e.value),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) onChanged(v);
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: ControlHeights.touchTargetMin,
      ),
      child: CheckboxListTile(
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
        title: Text(label, style: context.text.body),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        activeColor: context.colors.primary,
        checkColor: context.colors.onPrimary,
        side: BorderSide(color: context.colors.borderControl, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xs),
        ),
      ),
    ),
  );
}

class AppRadioGroup<T> extends StatelessWidget {
  const AppRadioGroup({
    super.key,
    required this.legend,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String legend;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: legend,
    child: RadioGroup<T>(
      groupValue: value,
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(legend, style: context.text.label),
          for (final e in options.entries)
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ControlHeights.touchTargetMin,
              ),
              child: RadioListTile<T>(
                value: e.key,
                title: Text(e.value, style: context.text.body),
                contentPadding: EdgeInsets.zero,
                activeColor: context.colors.primary,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Uses the native look on each platform (Cupertino switch on iOS, Material on Android).
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: ControlHeights.touchTargetMin,
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.text.body)),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: context.colors.primary,
            activeThumbColor: context.colors.onPrimary,
          ),
        ],
      ),
    ),
  );
}

class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: label,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: c.textPrimary.withValues(alpha: 0.06),
              blurRadius: 10,
              spreadRadius: -4,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final e in options.entries)
                Semantics(
                  button: true,
                  selected: e.key == value,
                  child: Press3D(
                    flat: e.key != value,
                    baseColor: c.surface,
                    radius: Radii.sm,
                    depth: 3,
                    neon: e.key == value ? c.primary : null,
                    neonStrength: 0.16,
                    semanticLabel: e.value,
                    onTap: () => onChanged(e.key),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: ControlHeights.touchTargetMin - 6,
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          e.value,
                          style: context.text.label.copyWith(
                            fontWeight: e.key == value
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: e.key == value
                                ? c.textPrimary
                                : c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tab bar + panels (indexed). Selected tab uses the primary colour and an underline.
class AppTabs extends StatefulWidget {
  const AppTabs({super.key, required this.tabs});
  final List<(String, Widget)> tabs;
  @override
  State<AppTabs> createState() => _AppTabsState();
}

class _AppTabsState extends State<AppTabs> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < widget.tabs.length; i++)
                Semantics(
                  button: true,
                  selected: i == _index,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _index = i),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: ControlHeights.touchTargetMin,
                      ),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: Space.s4,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: i == _index ? c.primary : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Text(
                        widget.tabs[i].$1,
                        style: context.text.label.copyWith(
                          color: i == _index ? c.primary : c.textSecondary,
                          fontWeight: i == _index
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: c.border),
        const SizedBox(height: Space.s4),
        widget.tabs[_index].$2,
      ],
    );
  }
}
