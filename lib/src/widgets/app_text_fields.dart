import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    this.hintText,
    this.controller,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.textInputAction,
    this.readOnly = false,
    this.isRequired = false,
    this.onTap,
    this.onChanged,
    super.key,
  });

  final String label;
  final String? hintText;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final bool readOnly;
  final bool isRequired;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _isObscured = true;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) {
      return;
    }
    oldWidget.controller?.removeListener(_handleControllerChanged);
    widget.controller?.addListener(_handleControllerChanged);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleControllerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final effectiveObscureText = widget.obscureText && _isObscured;
    final hasClearButton =
        !widget.readOnly &&
        widget.controller != null &&
        widget.controller!.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: widget.label,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            children: widget.isRequired
                ? [
                    TextSpan(
                      text: ' *',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]
                : const [],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          keyboardType: widget.keyboardType,
          maxLines: effectiveObscureText ? 1 : widget.maxLines,
          obscureText: effectiveObscureText,
          validator: widget.validator,
          textInputAction: widget.textInputAction,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          onChanged: widget.onChanged,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: widget.hintText,
            prefixIcon: widget.prefixIcon,
            suffixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            suffixIcon: _SuffixActions(
              customSuffixIcon: widget.suffixIcon,
              showClearButton: hasClearButton,
              showVisibilityToggle: widget.obscureText,
              isObscured: _isObscured,
              onClear: () {
                widget.controller?.clear();
                widget.onChanged?.call('');
              },
              onToggleVisibility: () {
                setState(() {
                  _isObscured = !_isObscured;
                });
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _SuffixActions extends StatelessWidget {
  const _SuffixActions({
    required this.showClearButton,
    required this.showVisibilityToggle,
    required this.isObscured,
    required this.onClear,
    required this.onToggleVisibility,
    this.customSuffixIcon,
  });

  final Widget? customSuffixIcon;
  final bool showClearButton;
  final bool showVisibilityToggle;
  final bool isObscured;
  final VoidCallback onClear;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];

    if (customSuffixIcon != null) {
      children.add(customSuffixIcon!);
    }
    if (showClearButton) {
      children.add(
        _ActionIconButton(
          icon: Icons.close_rounded,
          tooltip: 'Hapus isi',
          onPressed: onClear,
        ),
      );
    }
    if (showClearButton && showVisibilityToggle) {
      children.add(const SizedBox(width: 8));
    }
    if (showVisibilityToggle) {
      children.add(
        _ActionIconButton(
          icon: isObscured
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          tooltip: isObscured ? 'Tampilkan password' : 'Sembunyikan password',
          onPressed: onToggleVisibility,
        ),
      );
    }

    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Icon(icon, size: 20, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
