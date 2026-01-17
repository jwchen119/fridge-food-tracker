import 'package:flutter/material.dart';

/// 載入中覆蓋層 Widget
///
/// 在執行耗時操作時顯示載入指示器，防止用戶重複操作。
///
/// Validates: 錯誤處理 - 優化 UI 體驗和載入狀態
class LoadingOverlay extends StatelessWidget {
  /// 是否正在載入
  final bool isLoading;

  /// 子 Widget
  final Widget child;

  /// 載入提示文字
  final String? loadingText;

  /// 是否允許點擊穿透（預設不允許）
  final bool allowInteraction;

  /// 背景顏色
  final Color? backgroundColor;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.loadingText,
    this.allowInteraction = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: !allowInteraction,
              child: Container(
                color: backgroundColor ?? Colors.black.withValues(alpha: 0.3),
                child: Center(
                  child: _buildLoadingIndicator(context),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingIndicator(BuildContext context) {
    if (loadingText == null) {
      return const CircularProgressIndicator();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            loadingText!,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

/// 載入按鈕 Widget
///
/// 在執行操作時顯示載入狀態的按鈕。
///
/// Validates: 錯誤處理 - 優化 UI 體驗和載入狀態
class LoadingButton extends StatelessWidget {
  /// 是否正在載入
  final bool isLoading;

  /// 按鈕文字
  final String text;

  /// 點擊回調
  final VoidCallback? onPressed;

  /// 按鈕圖示
  final IconData? icon;

  /// 按鈕樣式
  final ButtonStyle? style;

  /// 是否為主要按鈕
  final bool isPrimary;

  const LoadingButton({
    super.key,
    required this.isLoading,
    required this.text,
    this.onPressed,
    this.icon,
    this.style,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    final buttonChild = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : icon != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                  Text(text),
                ],
              )
            : Text(text);

    if (isPrimary) {
      return ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: style,
        child: buttonChild,
      );
    }

    return TextButton(
      onPressed: isLoading ? null : onPressed,
      style: style,
      child: buttonChild,
    );
  }
}

/// 載入列表項目 Widget
///
/// 顯示載入中的列表項目骨架。
///
/// Validates: 錯誤處理 - 優化 UI 體驗和載入狀態
class LoadingListItem extends StatelessWidget {
  /// 是否顯示圖片佔位
  final bool showImage;

  /// 是否顯示副標題
  final bool showSubtitle;

  const LoadingListItem({
    super.key,
    this.showImage = true,
    this.showSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: showImage
            ? Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
              )
            : null,
        title: Container(
          height: 16,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        subtitle: showSubtitle
            ? Container(
                height: 12,
                width: 150,
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
              )
            : null,
        trailing: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// 載入列表 Widget
///
/// 顯示載入中的列表骨架。
///
/// Validates: 錯誤處理 - 優化 UI 體驗和載入狀態
class LoadingList extends StatelessWidget {
  /// 項目數量
  final int itemCount;

  /// 是否顯示圖片佔位
  final bool showImage;

  /// 是否顯示副標題
  final bool showSubtitle;

  const LoadingList({
    super.key,
    this.itemCount = 5,
    this.showImage = true,
    this.showSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return LoadingListItem(
          showImage: showImage,
          showSubtitle: showSubtitle,
        );
      },
    );
  }
}

/// 空狀態 Widget
///
/// 顯示列表為空時的提示。
///
/// Validates: 錯誤處理 - 優化 UI 體驗
class EmptyState extends StatelessWidget {
  /// 圖示
  final IconData icon;

  /// 標題
  final String title;

  /// 描述
  final String? description;

  /// 操作按鈕文字
  final String? actionText;

  /// 操作按鈕回調
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
