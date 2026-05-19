import 'dart:async';

import 'package:flutter/material.dart';
import 'package:panara_dialogs/panara_dialogs.dart';

import '../theme/app_colors.dart';

class AppDialogs {
  const AppDialogs._();

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Ya',
    String cancelText = 'Batal',
    bool danger = false,
  }) async {
    final completer = Completer<bool>();
    final dialogType = danger
        ? PanaraDialogType.error
        : PanaraDialogType.custom;
    final dialogColor = danger ? AppColors.danger : AppColors.primary;

    await PanaraConfirmDialog.showAnimatedGrow(
      context,
      title: title,
      message: message,
      confirmButtonText: confirmText,
      cancelButtonText: cancelText,
      panaraDialogType: dialogType,
      color: dialogColor,
      textColor: AppColors.textPrimary,
      buttonTextColor: Colors.white,
      barrierDismissible: false,
      onTapConfirm: () {
        if (!completer.isCompleted) {
          completer.complete(true);
        }
        Navigator.of(context, rootNavigator: true).pop();
      },
      onTapCancel: () {
        if (!completer.isCompleted) {
          completer.complete(false);
        }
        Navigator.of(context, rootNavigator: true).pop();
      },
    );

    return completer.future;
  }
}
