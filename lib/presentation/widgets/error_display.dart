import 'package:flutter/material.dart';

import '../../core/error/app_error.dart';

/// 錯誤訊息顯示 Widget
///
/// 提供統一的錯誤訊息顯示樣式，支援重試按鈕和替代方案提示。
///
/// Validates: Requirements 1.5, 錯誤處理
class ErrorDisplay extends StatelessWidget {
  /// 錯誤訊息
  final String message;

  /// 是否可重試
  final bool isRetryable;

  /// 重試回調
  final VoidCallback? onRetry;

  /// 替代方案提示
  final String? alternativeSuggestion;

  /// 替代方案回調
  final VoidCallback? onAlternative;

  /// 替代方案按鈕文字
  final String? alternativeButtonText;

  /// 關閉回調
  final VoidCallback? onDismiss;

  /// 是否顯示為內嵌樣式（用於表單中）
  final bool isInline;

  const ErrorDisplay({
    super.key,
    required this.message,
    this.isRetryable = false,
    this.onRetry,
    this.alternativeSuggestion,
    this.onAlternative,
    this.alternativeButtonText,
    this.onDismiss,
    this.isInline = true,
  });

  /// 從 AppError 建立 ErrorDisplay
  factory ErrorDisplay.fromAppError({
    Key? key,
    required AppError error,
    VoidCallback? onRetry,
    VoidCallback? onAlternative,
    String? alternativeButtonText,
    VoidCallback? onDismiss,
    bool isInline = true,
  }) {
    return ErrorDisplay(
      key: key,
      message: error.message,
      isRetryable: error.isRetryable,
      onRetry: onRetry,
      alternativeSuggestion: error.alternativeSuggestion,
      onAlternative: onAlternative,
      alternativeButtonText: alternativeButtonText,
      onDismiss: onDismiss,
      isInline: isInline,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isInline) {
      return _buildInlineError(context);
    }
    return _buildFullScreenError(context);
  }

  /// 建立內嵌錯誤顯示
  Widget _buildInlineError(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 14,
                  ),
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onDismiss,
                  color: Colors.red.shade700,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          if (alternativeSuggestion != null) ...[
            const SizedBox(height: 8),
            Text(
              alternativeSuggestion!,
              style: TextStyle(
                color: Colors.red.shade600,
                fontSize: 12,
              ),
            ),
          ],
          if (isRetryable || onAlternative != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onAlternative != null) ...[
                  TextButton(
                    onPressed: onAlternative,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(alternativeButtonText ?? '使用替代方案'),
                  ),
                  const SizedBox(width: 8),
                ],
                if (isRetryable && onRetry != null)
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('重試'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 建立全螢幕錯誤顯示
  Widget _buildFullScreenError(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.red.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            if (alternativeSuggestion != null) ...[
              const SizedBox(height: 8),
              Text(
                alternativeSuggestion!,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            if (isRetryable && onRetry != null)
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('重試'),
              ),
            if (onAlternative != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onAlternative,
                child: Text(alternativeButtonText ?? '使用替代方案'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 錯誤 SnackBar 顯示工具
///
/// 提供統一的 SnackBar 錯誤顯示方式。
///
/// Validates: Requirements 1.5, 錯誤處理
class ErrorSnackBar {
  /// 顯示錯誤 SnackBar
  static void show(
    BuildContext context, {
    required String message,
    bool isRetryable = false,
    VoidCallback? onRetry,
    Duration duration = const Duration(seconds: 5),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        action: isRetryable && onRetry != null
            ? SnackBarAction(
                label: '重試',
                onPressed: onRetry,
              )
            : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 從 AppError 顯示錯誤 SnackBar
  static void showFromAppError(
    BuildContext context, {
    required AppError error,
    VoidCallback? onRetry,
    Duration duration = const Duration(seconds: 5),
  }) {
    show(
      context,
      message: error.message,
      isRetryable: error.isRetryable,
      onRetry: onRetry,
      duration: duration,
    );
  }
}
