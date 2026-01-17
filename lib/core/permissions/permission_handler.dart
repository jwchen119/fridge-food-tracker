import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Permission types supported by the app.
///
/// Validates: Requirements 1.1, 3.5
enum AppPermission {
  /// Camera permission for capturing food photos.
  /// Required for: Requirements 1.1
  camera,

  /// Notification permission for expiry reminders.
  /// Required for: Requirements 3.5
  notification,
}

/// Result of a permission request.
class PermissionResult {
  /// Whether the permission was granted.
  final bool isGranted;

  /// Whether the permission was permanently denied.
  final bool isPermanentlyDenied;

  /// Whether the user should be shown a rationale.
  final bool shouldShowRationale;

  const PermissionResult({
    required this.isGranted,
    required this.isPermanentlyDenied,
    required this.shouldShowRationale,
  });

  /// Creates a granted result.
  const PermissionResult.granted()
      : isGranted = true,
        isPermanentlyDenied = false,
        shouldShowRationale = false;

  /// Creates a denied result.
  const PermissionResult.denied({this.shouldShowRationale = false})
      : isGranted = false,
        isPermanentlyDenied = false;

  /// Creates a permanently denied result.
  const PermissionResult.permanentlyDenied()
      : isGranted = false,
        isPermanentlyDenied = true,
        shouldShowRationale = false;
}

/// Handles permission requests with explanations and graceful denial handling.
///
/// This class provides:
/// - Permission status checking
/// - Rationale dialogs before requesting permissions
/// - Graceful handling of permission denial
/// - Guidance to settings when permission is permanently denied
///
/// Validates: Requirements 1.1, 1.4, 3.5, 錯誤處理
class AppPermissionHandler {
  /// Checks the current status of a permission.
  Future<PermissionResult> checkPermission(AppPermission permission) async {
    final status = await _getPermissionStatus(permission);
    return _mapStatusToResult(status);
  }

  /// Requests a permission with an optional rationale dialog.
  ///
  /// If [showRationale] is true and the permission requires rationale,
  /// a dialog will be shown before requesting the permission.
  ///
  /// Returns a [PermissionResult] indicating the outcome.
  Future<PermissionResult> requestPermission(
    AppPermission permission, {
    BuildContext? context,
    bool showRationale = true,
  }) async {
    // Check current status first
    final currentStatus = await _getPermissionStatus(permission);

    // If already granted, return immediately
    if (currentStatus.isGranted) {
      return const PermissionResult.granted();
    }

    // If permanently denied, guide to settings
    if (currentStatus.isPermanentlyDenied) {
      if (context != null && context.mounted) {
        await _showSettingsDialog(context, permission);
      }
      return const PermissionResult.permanentlyDenied();
    }

    // Show rationale dialog if needed
    if (showRationale && context != null && context.mounted) {
      final shouldProceed = await _showRationaleDialog(context, permission);
      if (!shouldProceed) {
        return const PermissionResult.denied(shouldShowRationale: true);
      }
    }

    // Request the permission
    final newStatus = await _requestPermission(permission);
    return _mapStatusToResult(newStatus);
  }

  /// Requests multiple permissions at once.
  ///
  /// Returns a map of permission to result.
  Future<Map<AppPermission, PermissionResult>> requestMultiplePermissions(
    List<AppPermission> permissions, {
    BuildContext? context,
    bool showRationale = true,
  }) async {
    final results = <AppPermission, PermissionResult>{};

    for (final permission in permissions) {
      results[permission] = await requestPermission(
        permission,
        context: context,
        showRationale: showRationale,
      );
    }

    return results;
  }

  /// Opens the app settings page.
  Future<void> openSettings() async {
    await openAppSettings();
  }

  /// Gets the permission object for an [AppPermission].
  Permission _getPermissionObject(AppPermission permission) {
    switch (permission) {
      case AppPermission.camera:
        return Permission.camera;
      case AppPermission.notification:
        return Permission.notification;
    }
  }

  /// Gets the current status of a permission.
  Future<PermissionStatus> _getPermissionStatus(AppPermission permission) async {
    final permissionObj = _getPermissionObject(permission);
    return await permissionObj.status;
  }

  /// Requests a permission and returns the new status.
  Future<PermissionStatus> _requestPermission(AppPermission permission) async {
    final permissionObj = _getPermissionObject(permission);
    return await permissionObj.request();
  }

  /// Maps a [PermissionStatus] to a [PermissionResult].
  PermissionResult _mapStatusToResult(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return const PermissionResult.granted();
    }
    if (status.isPermanentlyDenied) {
      return const PermissionResult.permanentlyDenied();
    }
    return PermissionResult.denied(
      shouldShowRationale: status.isDenied,
    );
  }

  /// Shows a rationale dialog explaining why the permission is needed.
  Future<bool> _showRationaleDialog(
    BuildContext context,
    AppPermission permission,
  ) async {
    final info = _getPermissionInfo(permission);

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(info.icon, color: Theme.of(context).primaryColor),
            const SizedBox(width: 12),
            Expanded(child: Text(info.title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(info.rationale),
            const SizedBox(height: 16),
            Text(
              info.usageDescription,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('稍後再說'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('允許'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Shows a dialog guiding the user to settings when permission is permanently denied.
  Future<void> _showSettingsDialog(
    BuildContext context,
    AppPermission permission,
  ) async {
    final info = _getPermissionInfo(permission);

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.settings, color: Colors.orange),
            const SizedBox(width: 12),
            const Expanded(child: Text('需要權限')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${info.title}權限已被拒絕。'),
            const SizedBox(height: 12),
            Text(info.settingsGuidance),
            const SizedBox(height: 16),
            if (info.alternativeOption != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: Colors.blue[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        info.alternativeOption!,
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop(true);
            },
            icon: const Icon(Icons.settings, size: 18),
            label: const Text('前往設定'),
          ),
        ],
      ),
    );

    if (result == true) {
      await openSettings();
    }
  }

  /// Gets the information for a permission type.
  _PermissionInfo _getPermissionInfo(AppPermission permission) {
    switch (permission) {
      case AppPermission.camera:
        return _PermissionInfo(
          title: '相機',
          icon: Icons.camera_alt,
          rationale: '我們需要相機權限來拍攝食品照片，幫助您更容易識別冰箱中的食品。',
          usageDescription: '照片僅儲存在您的裝置上，不會上傳至任何伺服器。',
          settingsGuidance: '請前往設定 > 應用程式 > 冰箱食物追蹤 > 權限，開啟相機權限。',
          alternativeOption: '您也可以使用文字輸入來新增食品。',
        );
      case AppPermission.notification:
        return _PermissionInfo(
          title: '通知',
          icon: Icons.notifications,
          rationale: '我們需要通知權限來提醒您食品即將過期或已過期，避免食物浪費。',
          usageDescription: '通知會在每天上午 9:00 檢查並發送，您可以隨時在設定中關閉。',
          settingsGuidance: '請前往設定 > 應用程式 > 冰箱食物追蹤 > 通知，開啟通知權限。',
          alternativeOption: null, // No alternative for notifications
        );
    }
  }
}

/// Information about a permission for display in dialogs.
class _PermissionInfo {
  final String title;
  final IconData icon;
  final String rationale;
  final String usageDescription;
  final String settingsGuidance;
  final String? alternativeOption;

  const _PermissionInfo({
    required this.title,
    required this.icon,
    required this.rationale,
    required this.usageDescription,
    required this.settingsGuidance,
    this.alternativeOption,
  });
}
