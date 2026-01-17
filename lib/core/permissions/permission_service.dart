import 'package:flutter/material.dart';
import 'permission_handler.dart';

/// Service for managing app permissions at startup and throughout the app lifecycle.
///
/// This service provides:
/// - Initial permission status checking
/// - Batch permission requests at app startup
/// - Permission status caching for quick access
///
/// Validates: Requirements 1.1, 3.5
class PermissionService {
  final AppPermissionHandler _handler;

  /// Cached permission statuses.
  final Map<AppPermission, PermissionResult> _cachedStatuses = {};

  /// Creates a new [PermissionService] instance.
  PermissionService({AppPermissionHandler? handler})
      : _handler = handler ?? AppPermissionHandler();

  /// Gets the cached status for a permission, or checks it if not cached.
  Future<PermissionResult> getStatus(AppPermission permission) async {
    if (_cachedStatuses.containsKey(permission)) {
      return _cachedStatuses[permission]!;
    }
    return await refreshStatus(permission);
  }

  /// Refreshes and caches the status for a permission.
  Future<PermissionResult> refreshStatus(AppPermission permission) async {
    final result = await _handler.checkPermission(permission);
    _cachedStatuses[permission] = result;
    return result;
  }

  /// Refreshes all permission statuses.
  Future<void> refreshAllStatuses() async {
    for (final permission in AppPermission.values) {
      await refreshStatus(permission);
    }
  }

  /// Requests a permission and updates the cache.
  Future<PermissionResult> requestPermission(
    AppPermission permission, {
    BuildContext? context,
    bool showRationale = true,
  }) async {
    final result = await _handler.requestPermission(
      permission,
      context: context,
      showRationale: showRationale,
    );
    _cachedStatuses[permission] = result;
    return result;
  }

  /// Requests essential permissions at app startup.
  ///
  /// This method requests notification permission which is essential for
  /// the app's core functionality (expiry reminders).
  ///
  /// Camera permission is requested on-demand when the user tries to use that feature.
  Future<void> requestEssentialPermissions({BuildContext? context}) async {
    // Only request notification permission at startup
    // Camera is requested on-demand
    await requestPermission(
      AppPermission.notification,
      context: context,
      showRationale: true,
    );
  }

  /// Shows a permission status summary dialog.
  ///
  /// This can be used in settings to show users which permissions are granted.
  Future<void> showPermissionStatusDialog(BuildContext context) async {
    await refreshAllStatuses();

    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security),
            SizedBox(width: 12),
            Text('權限狀態'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPermissionStatusTile(
              context,
              AppPermission.camera,
              '相機',
              Icons.camera_alt,
            ),
            _buildPermissionStatusTile(
              context,
              AppPermission.notification,
              '通知',
              Icons.notifications,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('關閉'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _handler.openSettings();
            },
            icon: const Icon(Icons.settings, size: 18),
            label: const Text('開啟設定'),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionStatusTile(
    BuildContext context,
    AppPermission permission,
    String title,
    IconData icon,
  ) {
    final status = _cachedStatuses[permission];
    final isGranted = status?.isGranted ?? false;
    final isPermanentlyDenied = status?.isPermanentlyDenied ?? false;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isGranted) {
      statusColor = Colors.green;
      statusText = '已允許';
      statusIcon = Icons.check_circle;
    } else if (isPermanentlyDenied) {
      statusColor = Colors.red;
      statusText = '已拒絕';
      statusIcon = Icons.cancel;
    } else {
      statusColor = Colors.orange;
      statusText = '未設定';
      statusIcon = Icons.help;
    }

    return ListTile(
      leading: Icon(icon, color: Theme.of(context).primaryColor),
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 4),
          Text(
            statusText,
            style: TextStyle(color: statusColor, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  /// Checks if all essential permissions are granted.
  Future<bool> areEssentialPermissionsGranted() async {
    final notificationStatus = await getStatus(AppPermission.notification);
    return notificationStatus.isGranted;
  }

  /// Checks if camera permission is granted.
  Future<bool> isCameraPermissionGranted() async {
    final status = await getStatus(AppPermission.camera);
    return status.isGranted;
  }

  /// Checks if notification permission is granted.
  Future<bool> isNotificationPermissionGranted() async {
    final status = await getStatus(AppPermission.notification);
    return status.isGranted;
  }
}
