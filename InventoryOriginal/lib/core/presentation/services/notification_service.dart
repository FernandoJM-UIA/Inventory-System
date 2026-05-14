import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/app_notification_widget.dart';
import '../../providers/navigator_provider.dart';

export '../widgets/app_notification_widget.dart' show NotificationType;

final notificationServiceProvider = Provider((ref) => NotificationService(ref));

class NotificationService {
  final Ref _ref;
  OverlayEntry? _currentEntry;
  
  NotificationService(this._ref);

  void show(
    String message, {
    NotificationType type = NotificationType.info,
    VoidCallback? onUndo,
    Duration? duration,
  }) {
    final navigatorState = _ref.read(navigatorKeyProvider).currentState;
    final overlayState = navigatorState?.overlay;
    
    if (overlayState == null) {
      // Fallback if overlay is not found via navigatorKey
      return;
    }

    // Force remove existing notification if any
    _currentEntry?.remove();
    _currentEntry = null;

    _currentEntry = OverlayEntry(
      builder: (context) => _NotificationOverlayWrapper(
        message: message,
        type: type,
        onUndo: onUndo,
        duration: duration ?? (type == NotificationType.error ? const Duration(seconds: 5) : const Duration(seconds: 3)),
        onDismissed: () {
           _currentEntry?.remove();
           _currentEntry = null;
        },
      ),
    );

    overlayState.insert(_currentEntry!);
  }

  void success(String message, {VoidCallback? onUndo}) => show(message, type: NotificationType.success, onUndo: onUndo);
  void error(String message) => show(message, type: NotificationType.error);
  void warning(String message) => show(message, type: NotificationType.warning);
  void info(String message) => show(message, type: NotificationType.info);
}

class _NotificationOverlayWrapper extends StatefulWidget {
  final String message;
  final NotificationType type;
  final VoidCallback? onUndo;
  final Duration duration;
  final VoidCallback onDismissed;

  const _NotificationOverlayWrapper({
    required this.message,
    required this.type,
    this.onUndo,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_NotificationOverlayWrapper> createState() => _NotificationOverlayWrapperState();
}

class _NotificationOverlayWrapperState extends State<_NotificationOverlayWrapper> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );

    _controller.forward();

    _timer = Timer(widget.duration, () {
      if (mounted) {
        _dismiss();
      }
    });
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 40,
      left: 20,
      right: 20,
      child: Center(
        child: AppNotificationWidget(
          message: widget.message,
          type: widget.type,
          animation: _animation,
          onUndo: widget.onUndo != null ? () {
             widget.onUndo!();
             _dismiss();
          } : null,
        ),
      ),
    );
  }
}
