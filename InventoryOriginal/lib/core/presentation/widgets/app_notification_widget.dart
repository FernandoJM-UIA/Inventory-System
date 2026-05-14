import 'package:flutter/material.dart';

enum NotificationType { success, error, warning, info }

class AppNotificationWidget extends StatelessWidget {
  final String message;
  final NotificationType type;
  final VoidCallback? onUndo;
  final Animation<double> animation;

  const AppNotificationWidget({
    super.key,
    required this.message,
    required this.animation,
    this.type = NotificationType.info,
    this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ScaleTransition(
        scale: animation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIcon(),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (onUndo != null) ...[
                const SizedBox(width: 8),
                const VerticalDivider(width: 1, color: Colors.grey, indent: 4, endIndent: 4),
                TextButton(
                  onPressed: onUndo,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    "UNDO",
                    style: TextStyle(
                      color: Color(0xFFE53935),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    IconData iconData;
    Color color;

    switch (type) {
      case NotificationType.success:
        iconData = Icons.check_circle;
        color = Colors.green;
        break;
      case NotificationType.error:
        iconData = Icons.error;
        color = const Color(0xFFE53935);
        break;
      case NotificationType.warning:
        iconData = Icons.warning;
        color = Colors.orange;
        break;
      case NotificationType.info:
        iconData = Icons.info;
        color = Colors.blue;
        break;
    }

    return Icon(iconData, color: color);
  }
}
