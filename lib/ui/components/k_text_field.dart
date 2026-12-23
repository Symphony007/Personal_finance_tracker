import 'package:flutter/services.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Text input matching Koshya design system section 7.
///
/// Height is at least 56 dp ([KSize.input]), filled with [KColors.surfaceMuted],
/// radius 16 ([KRadius.input]), with label above in [KText.secondary]. Validates
/// only on blur or submit (never per keystroke per guideline U4) and preserves
/// entered text when an error appears.
class KTextField extends StatefulWidget {
  const KTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hintText,
    this.helperText,
    this.errorText,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.disabledReason,
    this.numeric = false,
    this.textInputAction,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.hideLabel = false,
    this.compactHeight = false,
    this.obscureText = false,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? Function(String value)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final String? disabledReason;
  final bool numeric;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool hideLabel;
  final bool compactHeight;
  final bool obscureText;

  @override
  State<KTextField> createState() => _KTextFieldState();
}

class _KTextFieldState extends State<KTextField> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  bool _isFocused = false;
  bool _hadFocus = false;
  String? _validationError;

  TextEditingController get _controller =>
      widget.controller ?? (_internalController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  String? get _activeError => widget.errorText ?? _validationError;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _isFocused = _focusNode.hasFocus;
    _hadFocus = _isFocused;
  }

  @override
  void didUpdateWidget(KTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      _internalFocusNode?.removeListener(_handleFocusChange);
      _focusNode.addListener(_handleFocusChange);
      _isFocused = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    _internalController?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    final focused = _focusNode.hasFocus;
    if (focused) {
      _hadFocus = true;
      if (_isFocused != true) {
        setState(() => _isFocused = true);
      }
      return;
    }

    String? nextError = _validationError;
    if (_hadFocus && widget.enabled && widget.validator != null) {
      nextError = widget.validator!(_controller.text);
    }
    setState(() {
      _isFocused = false;
      _validationError = nextError;
    });
  }

  void _handleSubmitted(String value) {
    if (widget.enabled && widget.validator != null) {
      setState(() => _validationError = widget.validator!(value));
    }
    widget.onSubmitted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasError =
        widget.enabled && _activeError != null && _activeError!.isNotEmpty;
    final fillColor = widget.enabled ? p.surfaceMuted : p.silver;
    final borderColor = hasError
        ? p.destructive
        : (_isFocused && widget.enabled ? p.ink : KColors.transparent);
    final duration = reduceMotion
        ? KMotion.reduceMotion
        : (_isFocused || hasError ? KMotion.fastIn : KMotion.fastOut);
    final curve = reduceMotion
        ? Curves.linear
        : (_isFocused || hasError ? KMotion.enter : KMotion.exit);

    final labelColor = widget.enabled && _isFocused ? p.ink : p.textSecondary;

    final minHeight = widget.compactHeight ? KSize.button : KSize.input;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.hideLabel) ...[
          Text(
            widget.label,
            style: KText.secondary.copyWith(color: labelColor),
          ),
          const SizedBox(height: KSpace.xs),
        ],
        TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: borderColor),
          duration: duration,
          curve: curve,
          builder: (context, animatedBorder, child) {
            return Container(
              constraints: BoxConstraints(minHeight: minHeight),
              padding: EdgeInsets.symmetric(
                horizontal: KSpace.lg,
                vertical: widget.compactHeight ? 0 : KSpace.sm,
              ),
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.circular(KRadius.input),
                border: animatedBorder != null && animatedBorder.a > 0
                    ? Border.all(color: animatedBorder, width: KStroke.focus)
                    : null,
              ),
              alignment: Alignment.centerLeft,
              child: child,
            );
          },
          child: Row(
            children: [
              if (widget.prefixIcon != null) ...[
                IconTheme(
                  data: IconThemeData(
                    color: widget.hideLabel
                        ? p.textSecondary
                        : (widget.enabled ? p.ink : p.textSecondary),
                    size: widget.compactHeight
                        ? KGlassMetrics.searchIconSize
                        : KSpace.xl,
                  ),
                  child: widget.prefixIcon!,
                ),
                const SizedBox(width: KSpace.sm),
              ],
              Expanded(
                child: Semantics(
                  textField: true,
                  enabled: widget.enabled,
                  label: widget.label,
                  hint: !widget.enabled
                      ? widget.disabledReason
                      : (hasError ? _activeError : widget.helperText),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    obscureText: widget.obscureText,
                    enableSuggestions: !widget.obscureText,
                    autocorrect: !widget.obscureText,
                    maxLines: widget.obscureText ? 1 : widget.maxLines,
                    inputFormatters: widget.maxLength == null
                        ? null
                        : [LengthLimitingTextInputFormatter(widget.maxLength!)],
                    cursorColor: p.ink,
                    keyboardType: widget.numeric
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.text,
                    textInputAction: widget.textInputAction,
                    style: (widget.compactHeight ? KText.input : KText.body)
                        .copyWith(
                          color: widget.enabled ? p.ink : p.textSecondary,
                        ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: widget.hintText,
                      hintStyle:
                          (widget.compactHeight ? KText.input : KText.body)
                              .copyWith(color: p.textSecondary),
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                    ),
                    onChanged: widget.onChanged,
                    onSubmitted: _handleSubmitted,
                  ),
                ),
              ),
              if (widget.suffixIcon != null) ...[
                const SizedBox(width: KSpace.sm),
                IconTheme(
                  data: IconThemeData(color: p.textSecondary, size: KSpace.xl),
                  child: widget.suffixIcon!,
                ),
              ],
            ],
          ),
        ),
        if (!widget.enabled &&
            widget.disabledReason != null &&
            widget.disabledReason!.isNotEmpty) ...[
          const SizedBox(height: KSpace.xs),
          Text(
            widget.disabledReason!,
            style: KText.caption.copyWith(color: p.textSecondary),
          ),
        ] else if (hasError) ...[
          const SizedBox(height: KSpace.xs),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(top: KStroke.hairline),
                    child: KIcon('x', size: KSpace.lg, color: p.destructive),
                  ),
                ),
                const SizedBox(width: KSpace.xs),
                Expanded(
                  child: Text(
                    _activeError!,
                    style: KText.secondary.copyWith(color: p.destructive),
                  ),
                ),
              ],
            ),
          ),
        ] else if (widget.helperText != null &&
            widget.helperText!.isNotEmpty) ...[
          const SizedBox(height: KSpace.xs),
          Text(
            widget.helperText!,
            style: KText.secondary.copyWith(color: p.textSecondary),
          ),
        ],
      ],
    );
  }
}
