import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppFeedbackType { success, error, info, warning }

class AppFeedback {
  const AppFeedback._();

  static ({String message, AppFeedbackType type})? _pending;
  static const queuedRouteTransitionDelay = Duration(milliseconds: 320);

  static Future<void> show(
    BuildContext context, {
    required String message,
    AppFeedbackType type = AppFeedbackType.info,
  }) {
    final overlayContext = Navigator.of(context, rootNavigator: true).context;
    final topInset = MediaQuery.of(overlayContext).viewPadding.top;
    final scheme = _schemeFor(type);
    final textStyle = Theme.of(overlayContext).textTheme.bodyMedium?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      height: 1.4,
    );

    return Flushbar<void>(
      messageText: Text(message, style: textStyle),
      icon: Icon(scheme.icon, color: Colors.white, size: 24),
      duration: const Duration(seconds: 3),
      animationDuration: const Duration(milliseconds: 260),
      flushbarPosition: FlushbarPosition.TOP,
      flushbarStyle: FlushbarStyle.FLOATING,
      isDismissible: true,
      margin: EdgeInsets.fromLTRB(16, topInset + 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: BorderRadius.circular(16),
      backgroundColor: scheme.color,
      boxShadows: const [
        BoxShadow(
          color: Color(0x2617324D),
          blurRadius: 20,
          offset: Offset(0, 10),
        ),
      ],
      dismissDirection: FlushbarDismissDirection.HORIZONTAL,
    ).show(overlayContext);
  }

  static Future<void> success(BuildContext context, String message) {
    return show(context, message: message, type: AppFeedbackType.success);
  }

  static Future<void> error(BuildContext context, String message) {
    return show(context, message: message, type: AppFeedbackType.error);
  }

  static Future<void> info(BuildContext context, String message) {
    return show(context, message: message, type: AppFeedbackType.info);
  }

  static Future<void> warning(BuildContext context, String message) {
    return show(context, message: message, type: AppFeedbackType.warning);
  }

  static void queue({
    required String message,
    AppFeedbackType type = AppFeedbackType.info,
  }) {
    _pending = (message: message, type: type);
  }

  static void queueSuccess(String message) {
    queue(message: message, type: AppFeedbackType.success);
  }

  static void queueError(String message) {
    queue(message: message, type: AppFeedbackType.error);
  }

  static void queueInfo(String message) {
    queue(message: message, type: AppFeedbackType.info);
  }

  static void queueWarning(String message) {
    queue(message: message, type: AppFeedbackType.warning);
  }

  static Future<void> showQueuedIfAny(
    BuildContext context, {
    Duration delay = Duration.zero,
  }) async {
    final pending = _pending;
    if (pending == null) {
      return;
    }
    _pending = null;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
      if (!context.mounted) {
        _pending = pending;
        return;
      }
    }
    await show(context, message: pending.message, type: pending.type);
  }

  static ({Color color, IconData icon}) _schemeFor(AppFeedbackType type) {
    switch (type) {
      case AppFeedbackType.success:
        return (color: AppColors.success, icon: Icons.check_circle_rounded);
      case AppFeedbackType.error:
        return (color: AppColors.danger, icon: Icons.error_rounded);
      case AppFeedbackType.warning:
        return (color: AppColors.warning, icon: Icons.warning_amber_rounded);
      case AppFeedbackType.info:
        return (color: AppColors.primaryDark, icon: Icons.info_rounded);
    }
  }
}
