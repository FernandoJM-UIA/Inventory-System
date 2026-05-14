import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';

class FormUtils {
  /// Handles the professional flow after a successful form submission.
  /// 1. Dismisses the keyboard.
  /// 2. Shows a success notification.
  /// 3. Navigates back to the previous screen.
  static void handleSuccess(
    BuildContext context,
    WidgetRef ref,
    String message, {
    bool shouldPop = true,
  }) {
    // 1. Dismiss keyboard immediately
    FocusScope.of(context).unfocus();

    // 2. Show global success notification
    ref.read(notificationServiceProvider).success(message);

    // 3. Navigate back if requested
    if (shouldPop && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  /// Handles the professional flow after a form submission error.
  /// 1. Dismisses the keyboard (optional, usually good to let user see error without obstruction).
  /// 2. Shows an error notification.
  static void handleError(
    BuildContext context,
    WidgetRef ref,
    String message, {
    bool hideKeyboard = true,
  }) {
    if (hideKeyboard) {
      FocusScope.of(context).unfocus();
    }
    
    ref.read(notificationServiceProvider).error(message);
  }
}
