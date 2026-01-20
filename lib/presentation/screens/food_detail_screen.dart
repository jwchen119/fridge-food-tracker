import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/error/app_error.dart';
import '../../domain/entities/food_item.dart';
import '../../domain/entities/food_category.dart';
import '../../domain/entities/food_status.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/services/image_processor.dart';
import '../widgets/error_display.dart';
import '../widgets/loading_overlay.dart';
import 'edit_food_screen.dart';

/// 食品詳情頁面
///
/// 顯示食品的詳細資訊，包括名稱、照片、保存期限、剩餘天數、分類和狀態。
/// 提供編輯和刪除按鈕。
///
/// Validates: Requirements 4.2, 4.3, 4.4, 4.5, 5.4
class FoodDetailScreen extends StatefulWidget {
  /// 要顯示的食品項目
  final FoodItem food;

  /// 食品儲存庫，用於編輯和刪除操作
  final FoodRepository? foodRepository;

  /// 圖片處理器，用於刪除食品時同時刪除照片
  final ImageProcessor? imageProcessor;

  const FoodDetailScreen({
    super.key,
    required this.food,
    this.foodRepository,
    this.imageProcessor,
  });

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  /// 當前顯示的食品項目（可能被編輯更新）
  late FoodItem _currentFood;

  /// 是否正在刪除中
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _currentFood = widget.food;
  }

  /// 導航至編輯頁面
  ///
  /// Validates: Requirement 4.3
  Future<void> _navigateToEditScreen() async {
    if (widget.foodRepository == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('編輯功能尚未初始化')),
      );
      return;
    }

    final updatedFood = await Navigator.of(context).push<FoodItem>(
      MaterialPageRoute(
        builder: (context) => EditFoodScreen(
          food: _currentFood,
          foodRepository: widget.foodRepository!,
        ),
      ),
    );

    // 如果有更新，更新當前顯示的食品資料
    if (updatedFood != null && mounted) {
      setState(() {
        _currentFood = updatedFood;
      });
    }
  }

  /// 顯示刪除確認對話框
  ///
  /// 當用戶選擇刪除食品時，顯示確認對話框。
  /// 如果用戶確認刪除，則刪除食品項目及其相關照片。
  ///
  /// Validates: Requirements 4.4, 4.5, 5.4
  Future<void> _showDeleteConfirmationDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('確認刪除'),
          content: Text('確定要刪除「${_currentFood.name}」嗎？此操作無法復原。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('刪除'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteFood();
    }
  }

  /// 執行刪除食品操作
  ///
  /// 刪除食品項目及其相關照片，然後導航回食品清單。
  /// 提供詳細的錯誤訊息。
  ///
  /// Validates: Requirements 4.5, 5.4, 錯誤處理
  Future<void> _deleteFood() async {
    if (widget.foodRepository == null) {
      if (mounted) {
        ErrorSnackBar.showFromAppError(
          context,
          error: AppError.fromType(AppErrorType.databaseInitFailed),
        );
      }
      return;
    }

    if (_currentFood.id == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('無法刪除：食品項目 ID 無效')),
        );
      }
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      // 如果食品有照片，先刪除照片檔案
      // Validates: Requirements 5.4
      if (_currentFood.imagePath != null && 
          _currentFood.imagePath!.isNotEmpty &&
          widget.imageProcessor != null) {
        try {
          await widget.imageProcessor!.deleteImage(_currentFood.imagePath!);
        } catch (e) {
          // 照片刪除失敗不影響食品刪除，但顯示警告
          // Validates: 錯誤處理 - 圖片刪除失敗
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppError.fromType(AppErrorType.imageDeletionFailed).message,
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      }

      // 從資料庫刪除食品項目
      // Validates: Requirements 4.5
      await widget.foodRepository!.deleteFood(_currentFood.id!);

      // 導航回食品清單
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已刪除「${_currentFood.name}」')),
        );
        Navigator.of(context).pop(true); // 返回 true 表示已刪除
      }
    } catch (e) {
      if (mounted) {
        ErrorSnackBar.showFromAppError(
          context,
          error: AppError.fromType(AppErrorType.databaseWriteFailed, originalError: e),
          onRetry: _deleteFood,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      isLoading: _isDeleting,
      loadingText: '正在刪除...',
      child: Scaffold(
        appBar: AppBar(
          title: const Text('食品詳情'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            // 編輯按鈕 - Validates: Requirement 4.3
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: '編輯',
              onPressed: _isDeleting ? null : _navigateToEditScreen,
            ),
            // 刪除按鈕 - Validates: Requirements 4.4, 4.5, 5.4
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: '刪除',
              onPressed: _isDeleting ? null : _showDeleteConfirmationDialog,
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 食品照片
              _buildFoodImage(context),
              // 食品資訊
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 食品名稱
                    _buildFoodName(context),
                    const SizedBox(height: 16),
                    // 狀態指示器
                    _buildStatusIndicator(context),
                    const SizedBox(height: 24),
                    // 詳細資訊卡片
                    _buildInfoCard(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 建立食品照片區域
  Widget _buildFoodImage(BuildContext context) {
    if (_currentFood.imagePath != null && _currentFood.imagePath!.isNotEmpty) {
      return Container(
        width: double.infinity,
        constraints: const BoxConstraints(
          minHeight: 200,
          maxHeight: 400,
        ),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Image.file(
          File(_currentFood.imagePath!),
          fit: BoxFit.contain, // 保持原始比例，不裁切
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholderImage(context, 250);
          },
        ),
      );
    }
    return _buildPlaceholderImage(context, 250);
  }

  /// 建立佔位圖片
  Widget _buildPlaceholderImage(BuildContext context, double height) {
    return Container(
      width: double.infinity,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.fastfood,
            size: 80,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            '無照片',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// 建立食品名稱
  Widget _buildFoodName(BuildContext context) {
    return Text(
      _currentFood.name,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  /// 建立狀態指示器
  ///
  /// 以顏色和文字顯示食品狀態
  /// Validates: Requirements 4.6
  Widget _buildStatusIndicator(BuildContext context) {
    final statusColor = _getStatusColor();
    final statusText = _getStatusText();
    final statusIcon = _getStatusIcon();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: statusColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// 建立資訊卡片
  Widget _buildInfoCard(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 分類
            _buildInfoRow(
              context,
              icon: Icons.category,
              label: '分類',
              value: _currentFood.category.displayName,
            ),
            const Divider(height: 24),
            // 保存期限
            _buildInfoRow(
              context,
              icon: Icons.calendar_today,
              label: '保存期限',
              value: _formatExpiryDate(),
            ),
            const Divider(height: 24),
            // 剩餘天數
            _buildInfoRow(
              context,
              icon: Icons.timer,
              label: '剩餘天數',
              value: _formatDaysUntilExpiry(),
              valueColor: _getStatusColor(),
            ),
            const Divider(height: 24),
            // 預警天數
            _buildInfoRow(
              context,
              icon: Icons.notifications,
              label: '預警天數',
              value: '${_currentFood.warningDays} 天',
            ),
            const Divider(height: 24),
            // 建立時間
            _buildInfoRow(
              context,
              icon: Icons.access_time,
              label: '新增時間',
              value: _formatCreatedAt(),
            ),
          ],
        ),
      ),
    );
  }

  /// 建立資訊列
  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 24, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 格式化保存期限日期
  String _formatExpiryDate() {
    final formatter = DateFormat('yyyy年MM月dd日');
    return formatter.format(_currentFood.expiryDate);
  }

  /// 格式化剩餘天數
  String _formatDaysUntilExpiry() {
    final days = _currentFood.daysUntilExpiry;
    if (days < 0) {
      return '已過期 ${-days} 天';
    } else if (days == 0) {
      return '今天到期';
    } else if (days == 1) {
      return '明天到期';
    } else {
      return '還有 $days 天';
    }
  }

  /// 格式化建立時間
  String _formatCreatedAt() {
    final formatter = DateFormat('yyyy年MM月dd日 HH:mm');
    return formatter.format(_currentFood.createdAt);
  }

  /// 取得狀態對應的顏色
  ///
  /// - 綠色：安全
  /// - 黃色/橙色：即將過期
  /// - 紅色：已過期
  ///
  /// Validates: Requirements 4.6
  Color _getStatusColor() {
    switch (_currentFood.status) {
      case FoodStatus.safe:
        return Colors.green;
      case FoodStatus.warning:
        return Colors.orange;
      case FoodStatus.expired:
        return Colors.red;
    }
  }

  /// 取得狀態對應的文字
  String _getStatusText() {
    switch (_currentFood.status) {
      case FoodStatus.safe:
        return '安全';
      case FoodStatus.warning:
        return '即將過期';
      case FoodStatus.expired:
        return '已過期';
    }
  }

  /// 取得狀態對應的圖示
  IconData _getStatusIcon() {
    switch (_currentFood.status) {
      case FoodStatus.safe:
        return Icons.check_circle;
      case FoodStatus.warning:
        return Icons.warning;
      case FoodStatus.expired:
        return Icons.error;
    }
  }
}
