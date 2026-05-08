import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/authorization_service.dart';

/// A widget that only builds its child if the user has the required permissions.
/// Otherwise, it builds a fallback widget (defaults to SizedBox.shrink()).
class PermissionGate extends ConsumerWidget {
  final List<String> permissions;
  final bool requireAll;
  final Widget child;
  final Widget fallback;

  const PermissionGate({
    super.key,
    required this.permissions,
    required this.child,
    this.requireAll = false,
    this.fallback = const SizedBox.shrink(),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authorizationServiceProvider);
    
    final bool hasPermission = requireAll 
        ? authService.canAll(permissions) 
        : authService.canAny(permissions);

    if (hasPermission) {
      return child;
    }
    
    return fallback;
  }
}

/// A widget that displays its child normally if the user has permissions,
/// but fades it out and ignores pointer events if they do not.
class DisabledActionWrapper extends ConsumerWidget {
  final List<String> permissions;
  final bool requireAll;
  final Widget child;

  const DisabledActionWrapper({
    super.key,
    required this.permissions,
    required this.child,
    this.requireAll = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authorizationServiceProvider);
    
    final bool hasPermission = requireAll 
        ? authService.canAll(permissions) 
        : authService.canAny(permissions);

    if (hasPermission) {
      return child;
    }
    
    return Opacity(
      opacity: 0.5,
      child: IgnorePointer(
        ignoring: true,
        child: child,
      ),
    );
  }
}
