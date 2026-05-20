import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.loadingLabel,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w600,
    this.fullRounded = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final String? loadingLabel;
  final Color backgroundColor;
  final Color foregroundColor;
  final double fontSize;
  final FontWeight fontWeight;
  final bool fullRounded;

  @override
  Widget build(BuildContext context) {
    return _ButtonFrame(
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: _primaryStyle(),
        child: _ButtonContent(
          label: label,
          loadingLabel: loadingLabel,
          icon: icon,
          isLoading: isLoading,
          foregroundColor: foregroundColor,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
    );
  }

  ButtonStyle _primaryStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(fullRounded ? 999 : 12),
      ),
    );
  }
}

class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.loadingLabel,
    this.foregroundColor = AppColors.primary,
    this.borderColor = AppColors.border,
    this.backgroundColor = AppColors.surface,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w600,
    this.verticalPadding = 18,
    this.fullRounded = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final String? loadingLabel;
  final Color foregroundColor;
  final Color borderColor;
  final Color backgroundColor;
  final double fontSize;
  final FontWeight fontWeight;
  final double verticalPadding;
  final bool fullRounded;

  @override
  Widget build(BuildContext context) {
    return _ButtonFrame(
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: _secondaryStyle(),
        child: _ButtonContent(
          label: label,
          loadingLabel: loadingLabel,
          icon: icon,
          isLoading: isLoading,
          foregroundColor: foregroundColor,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
    );
  }

  ButtonStyle _secondaryStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: foregroundColor,
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: verticalPadding),
      side: BorderSide(color: borderColor),
      backgroundColor: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(fullRounded ? 999 : 12),
      ),
    );
  }
}

class _ButtonFrame extends StatelessWidget {
  const _ButtonFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: double.infinity, child: child);
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.isLoading,
    required this.foregroundColor,
    required this.fontSize,
    required this.fontWeight,
    this.loadingLabel,
    this.icon,
  });

  final String label;
  final String? loadingLabel;
  final IconData? icon;
  final bool isLoading;
  final Color foregroundColor;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final effectiveLabel = isLoading ? (loadingLabel ?? 'Memproses...') : label;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Row(
        key: ValueKey('$effectiveLabel-$isLoading'),
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
              ),
            )
          else if (icon != null)
            Icon(icon, size: 20, color: foregroundColor),
          if (isLoading || icon != null) const SizedBox(width: 10),
          Text(
            effectiveLabel,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
