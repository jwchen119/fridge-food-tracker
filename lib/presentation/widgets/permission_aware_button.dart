import 'package:flutter/material.dart';
import '../../core/permissions/permission_handler.dart';

/// A button that checks and requests permission before executing an action.
///
/// This widget provides a consistent way to handle permission-gated actions
/// throughout the app, showing appropriate dialogs and handling denial gracefully.
///
/// Validates: Requirements 1.1, 1.4, 3.5, 錯誤處理
class PermissionAwareButton extends StatefulWidget {
  /// The permission required for this action.
  final AppPermission permission;

  /// The action to execute when permission is granted.
  final VoidCallback onPermissionGranted;

  /// Optional callback when permission is denied.
  final VoidCallback? onPermissionDenied;

  /// The child widget to display.
  final Widget child;

  /// Whether to show the rationale dialog before requesting.
  final bool showRationale;

  const PermissionAwareButton({
    super.key,
    required this.permission,
    required this.onPermissionGranted,
    this.onPermissionDenied,
    required this.child,
    this.showRationale = true,
  });

  @override
  State<PermissionAwareButton> createState() => _PermissionAwareButtonState();
}

class _PermissionAwareButtonState extends State<PermissionAwareButton> {
  final _permissionHandler = AppPermissionHandler();
  bool _isLoading = false;

  Future<void> _handleTap() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final result = await _permissionHandler.requestPermission(
        widget.permission,
        context: context,
        showRationale: widget.showRationale,
      );

      if (!mounted) return;

      if (result.isGranted) {
        widget.onPermissionGranted();
      } else {
        widget.onPermissionDenied?.call();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: AbsorbPointer(
        absorbing: _isLoading,
        child: Opacity(
          opacity: _isLoading ? 0.6 : 1.0,
          child: widget.child,
        ),
      ),
    );
  }
}

/// A helper widget that wraps an IconButton with permission handling.
///
/// Validates: Requirements 1.1, 1.4, 3.5
class PermissionAwareIconButton extends StatelessWidget {
  /// The permission required for this action.
  final AppPermission permission;

  /// The action to execute when permission is granted.
  final VoidCallback onPermissionGranted;

  /// Optional callback when permission is denied.
  final VoidCallback? onPermissionDenied;

  /// The icon to display.
  final IconData icon;

  /// The tooltip for the button.
  final String? tooltip;

  /// The color of the icon.
  final Color? color;

  /// The size of the icon.
  final double? iconSize;

  /// Whether to show the rationale dialog before requesting.
  final bool showRationale;

  const PermissionAwareIconButton({
    super.key,
    required this.permission,
    required this.onPermissionGranted,
    this.onPermissionDenied,
    required this.icon,
    this.tooltip,
    this.color,
    this.iconSize,
    this.showRationale = true,
  });

  @override
  Widget build(BuildContext context) {
    return PermissionAwareButton(
      permission: permission,
      onPermissionGranted: onPermissionGranted,
      onPermissionDenied: onPermissionDenied,
      showRationale: showRationale,
      child: IconButton(
        icon: Icon(icon),
        tooltip: tooltip,
        color: color,
        iconSize: iconSize,
        onPressed: () {}, // Handled by PermissionAwareButton
      ),
    );
  }
}

/// A helper widget that wraps an ElevatedButton with permission handling.
///
/// Validates: Requirements 1.1, 1.4, 3.5
class PermissionAwareElevatedButton extends StatelessWidget {
  /// The permission required for this action.
  final AppPermission permission;

  /// The action to execute when permission is granted.
  final VoidCallback onPermissionGranted;

  /// Optional callback when permission is denied.
  final VoidCallback? onPermissionDenied;

  /// The child widget to display in the button.
  final Widget child;

  /// The button style.
  final ButtonStyle? style;

  /// Whether to show the rationale dialog before requesting.
  final bool showRationale;

  const PermissionAwareElevatedButton({
    super.key,
    required this.permission,
    required this.onPermissionGranted,
    this.onPermissionDenied,
    required this.child,
    this.style,
    this.showRationale = true,
  });

  @override
  Widget build(BuildContext context) {
    return PermissionAwareButton(
      permission: permission,
      onPermissionGranted: onPermissionGranted,
      onPermissionDenied: onPermissionDenied,
      showRationale: showRationale,
      child: ElevatedButton(
        style: style,
        onPressed: () {}, // Handled by PermissionAwareButton
        child: child,
      ),
    );
  }
}
