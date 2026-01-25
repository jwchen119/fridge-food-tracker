import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/food_item.dart';
import '../../domain/entities/food_category.dart';
import '../../domain/entities/food_status.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/services/image_processor.dart';
import '../../data/services/image_processor_impl.dart';
import '../providers/food_list_provider.dart';
import '../widgets/error_display.dart';
import '../widgets/image_preview_dialog.dart';
import '../widgets/loading_overlay.dart';
import 'add_food_screen.dart';
import 'food_detail_screen.dart';
import 'settings_screen.dart';

/// 食品清單頁面
/// 
/// 顯示所有食品項目，依保存期限排序（最近過期的在前）。
/// 以顏色標示食品狀態：綠色（安全）、黃色（即將過期）、紅色（已過期）。
/// 支援多選模式進行批次刪除。
/// 提供「清除所有過期食品」快速操作功能。
/// 
/// Validates: Requirements 4.1, 4.6, 8.1, 8.2, 8.3, 8.4, 8.5, 8.6, 8.7
class FoodListScreen extends StatefulWidget {
  /// 食品儲存庫，用於傳遞給新增食品頁面
  final FoodRepository? foodRepository;

  /// 圖片處理器，用於刪除食品時同時刪除照片
  final ImageProcessor? imageProcessor;

  const FoodListScreen({
    super.key,
    this.foodRepository,
    this.imageProcessor,
  });

  @override
  State<FoodListScreen> createState() => _FoodListScreenState();
}

class _FoodListScreenState extends State<FoodListScreen> {
  @override
  void initState() {
    super.initState();
    // 載入食品清單
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FoodListProvider>().loadFoods();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FoodListProvider>(
      builder: (context, provider, child) {
        return PopScope(
          // 當處於多選模式時，攔截返回鍵
          canPop: !provider.isMultiSelectMode,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && provider.isMultiSelectMode) {
              // 退出多選模式而不是退出 APP
              provider.exitMultiSelectMode();
            }
          },
          child: Scaffold(
            appBar: provider.isMultiSelectMode
                ? _buildMultiSelectAppBar(context, provider)
                : _buildNormalAppBar(context, provider),
            body: _buildBody(context, provider),
            floatingActionButton: provider.isMultiSelectMode
                ? null
                : _buildFloatingActionButton(context),
          ),
        );
      },
    );
  }

  /// 建立一般模式的 AppBar
  /// 
  /// Validates: Requirements 8.5
  PreferredSizeWidget _buildNormalAppBar(
      BuildContext context, FoodListProvider provider) {
    return AppBar(
      title: const Text('鮮食管家'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      actions: [
        // 分類篩選按鈕
        _buildCategoryFilterButton(context),
        // 更多選項按鈕（包含清除過期食品）
        _buildMoreOptionsButton(context, provider),
      ],
    );
  }

  /// 建立更多選項按鈕
  /// 
  /// Validates: Requirements 8.5
  Widget _buildMoreOptionsButton(
      BuildContext context, FoodListProvider provider) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: '更多選項',
      onSelected: (value) {
        if (value == 'clear_expired') {
          _showClearExpiredConfirmDialog(context, provider);
        } else if (value == 'settings') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SettingsScreen()),
          );
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'clear_expired',
          child: Row(
            children: [
              Icon(Icons.delete_sweep, color: Colors.red),
              SizedBox(width: 8),
              Text('清除所有過期食品'),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.settings),
              SizedBox(width: 8),
              Text('設定'),
            ],
          ),
        ),
      ],
    );
  }

  /// 顯示清除過期食品確認對話框
  /// 
  /// Validates: Requirements 8.6
  Future<void> _showClearExpiredConfirmDialog(
      BuildContext context, FoodListProvider provider) async {
    // 先取得過期食品清單
    final expiredFoods = await provider.getExpiredFoods();

    if (!context.mounted) return;

    if (expiredFoods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('目前沒有過期的食品'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清除所有過期食品'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '以下 ${expiredFoods.length} 個食品已過期，確定要全部刪除嗎？',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: expiredFoods.length,
                  itemBuilder: (context, index) {
                    final food = expiredFoods[index];
                    final daysExpired = -food.daysUntilExpiry;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.warning, color: Colors.red, size: 20),
                      title: Text(food.name),
                      subtitle: Text(
                        '已過期 $daysExpired 天',
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '此操作無法復原。',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('全部刪除'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success = await provider.clearAllExpiredFoods();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? '已清除 ${expiredFoods.length} 個過期食品'
                  : '清除過期食品失敗，請重試',
            ),
          ),
        );
      }
    }
  }

  /// 建立多選模式的 AppBar
  /// 
  /// Validates: Requirements 8.2, 8.3
  PreferredSizeWidget _buildMultiSelectAppBar(
      BuildContext context, FoodListProvider provider) {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => provider.exitMultiSelectMode(),
        tooltip: '取消選擇',
      ),
      title: Text('已選擇 ${provider.selectedCount} 項'),
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      actions: [
        // 全選/取消全選按鈕
        IconButton(
          icon: Icon(
            provider.selectedCount == provider.foods.length
                ? Icons.deselect
                : Icons.select_all,
          ),
          onPressed: () {
            if (provider.selectedCount == provider.foods.length) {
              provider.deselectAll();
            } else {
              provider.selectAll();
            }
          },
          tooltip: provider.selectedCount == provider.foods.length
              ? '取消全選'
              : '全選',
        ),
        // 刪除按鈕
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: provider.selectedCount > 0
              ? () => _showBatchDeleteConfirmDialog(context, provider)
              : null,
          tooltip: '刪除選中項目',
        ),
      ],
    );
  }

  /// 建立頁面主體
  ///
  /// 根據載入狀態顯示不同的 UI：
  /// - 載入中：顯示載入骨架
  /// - 錯誤：顯示錯誤訊息和重試按鈕
  /// - 空清單：顯示空狀態提示
  /// - 有資料：顯示食品清單
  ///
  /// Validates: 錯誤處理 - 優化 UI 體驗和載入狀態
  Widget _buildBody(BuildContext context, FoodListProvider provider) {
    if (provider.isLoading) {
      return const LoadingList(
        itemCount: 5,
        showImage: true,
        showSubtitle: true,
      );
    }

    if (provider.errorMessage != null) {
      return ErrorDisplay(
        message: provider.errorMessage!,
        isRetryable: true,
        onRetry: () => provider.loadFoods(),
        isInline: false,
      );
    }

    final foods = provider.foods;

    if (foods.isEmpty) {
      return EmptyState(
        icon: Icons.kitchen,
        title: provider.selectedCategory != null
            ? '此分類沒有食品'
            : '冰箱是空的',
        description: provider.selectedCategory != null
            ? '嘗試選擇其他分類或新增食品'
            : '點擊右下角按鈕新增食品',
        actionText: provider.selectedCategory != null ? '清除篩選' : null,
        onAction: provider.selectedCategory != null
            ? () => provider.setCategory(null)
            : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.refresh(),
      child: ListView.builder(
        itemCount: foods.length,
        // 性能優化：不自動保持子項目狀態，減少記憶體使用
        addAutomaticKeepAlives: false,
        // 性能優化：添加重繪邊界，避免不必要的重繪
        addRepaintBoundaries: true,
        itemBuilder: (context, index) {
          return _FoodListItem(
            food: foods[index],
            foodRepository: widget.foodRepository,
            imageProcessor: widget.imageProcessor,
            isMultiSelectMode: provider.isMultiSelectMode,
            isSelected: foods[index].id != null &&
                provider.isSelected(foods[index].id!),
            onLongPress: () {
              if (!provider.isMultiSelectMode && foods[index].id != null) {
                provider.enterMultiSelectMode(initialId: foods[index].id);
              }
            },
            onTap: () {
              if (provider.isMultiSelectMode && foods[index].id != null) {
                provider.toggleSelection(foods[index].id!);
              }
            },
          );
        },
      ),
    );
  }

  /// 建立浮動操作按鈕
  Widget _buildFloatingActionButton(BuildContext context) {
    return FloatingActionButton(
      onPressed: () async {
        // 先取得 provider 的參考，避免 async gap 問題
        final provider = context.read<FoodListProvider>();

        // 導航至新增食品頁面
        final result = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (context) => AddFoodScreen(
              foodRepository: widget.foodRepository,
            ),
          ),
        );

        // 如果新增成功，重新載入食品清單
        if (result == true) {
          provider.loadFoods();
        }
      },
      tooltip: '新增食品',
      child: const Icon(Icons.add),
    );
  }

  /// 顯示批次刪除確認對話框
  /// 
  /// Validates: Requirements 8.3
  Future<void> _showBatchDeleteConfirmDialog(
      BuildContext context, FoodListProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確認刪除'),
        content: Text('確定要刪除選中的 ${provider.selectedCount} 個食品項目嗎？\n\n此操作無法復原。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('刪除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await provider.deleteSelectedFoods();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? '已刪除選中的食品' : '刪除失敗，請重試'),
          ),
        );
      }
    }
  }

  /// 建立分類篩選按鈕
  Widget _buildCategoryFilterButton(BuildContext context) {
    return Consumer<FoodListProvider>(
      builder: (context, provider, child) {
        return PopupMenuButton<String>(
          icon: Icon(
            Icons.filter_list,
            color: provider.selectedCategory != null
                ? Theme.of(context).colorScheme.primary
                : null,
          ),
          tooltip: '篩選分類',
          onSelected: (value) {
            if (value == 'all') {
              provider.setCategory(null);
            } else {
              final category = FoodCategory.values.firstWhere(
                (c) => c.name == value,
                orElse: () => FoodCategory.other,
              );
              provider.setCategory(category);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem<String>(
              value: 'all',
              child: Row(
                children: [
                  if (provider.selectedCategory == null)
                    const Icon(Icons.check, size: 18)
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 8),
                  const Text('全部'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            ...FoodCategory.values.map((category) {
              return PopupMenuItem<String>(
                value: category.name,
                child: Row(
                  children: [
                    if (provider.selectedCategory == category)
                      const Icon(Icons.check, size: 18)
                    else
                      const SizedBox(width: 18),
                    const SizedBox(width: 8),
                    Text(category.displayName),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

/// 食品清單項目 Widget
/// 
/// Validates: Requirements 8.1, 8.2
class _FoodListItem extends StatelessWidget {
  final FoodItem food;
  final FoodRepository? foodRepository;
  final ImageProcessor? imageProcessor;
  final bool isMultiSelectMode;
  final bool isSelected;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;

  const _FoodListItem({
    required this.food,
    this.foodRepository,
    this.imageProcessor,
    this.isMultiSelectMode = false,
    this.isSelected = false,
    this.onLongPress,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: isSelected
          ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5)
          : null,
      child: ListTile(
        leading: _buildLeadingWidget(context),
        title: Text(
          food.name,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '${food.categoryName} · ${_formatExpiryInfo()}',
          style: TextStyle(color: _getStatusColor()),
        ),
        trailing: _buildTrailingWidget(),
        onTap: isMultiSelectMode ? onTap : () => _navigateToDetail(context),
        onLongPress: onLongPress,
      ),
    );
  }

  /// 建立左側 Widget（多選模式顯示勾選框，一般模式顯示圖片）
  /// 
  /// Validates: Requirements 8.2
  Widget _buildLeadingWidget(BuildContext context) {
    if (isMultiSelectMode) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: isSelected,
            onChanged: (_) => onTap?.call(),
          ),
          _buildImageWidget(context),
        ],
      );
    }
    return _buildImageWidget(context);
  }

  /// 建立圖片 Widget
  /// 
  /// 如果食品有照片，點擊可放大預覽
  /// 使用 cacheWidth/cacheHeight 優化記憶體使用，避免載入完整尺寸圖片
  Widget _buildImageWidget(BuildContext context) {
    if (food.imagePath != null && food.imagePath!.isNotEmpty) {
      // 取得設備像素比，計算實際需要的像素尺寸
      final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
      final cacheSize = (56 * devicePixelRatio).round();
      
      return GestureDetector(
        onTap: () {
          // 點擊圖片放大預覽
          ImagePreviewDialog.show(
            context,
            imagePath: food.imagePath!,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(food.imagePath!),
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            // 限制解碼尺寸，大幅減少記憶體使用
            cacheWidth: cacheSize,
            cacheHeight: cacheSize,
            // 使用 gaplessPlayback 避免圖片切換時閃爍
            gaplessPlayback: true,
            errorBuilder: (ctx, error, stackTrace) {
              return _buildDefaultIcon(ctx);
            },
          ),
        ),
      );
    }
    return _buildDefaultIcon(context);
  }

  /// 建立預設圖示
  Widget _buildDefaultIcon(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.fastfood,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  /// 建立右側 Widget
  Widget _buildTrailingWidget() {
    return _buildStatusIndicator();
  }

  /// 導航至食品詳情頁面
  Future<void> _navigateToDetail(BuildContext context) async {
    // 先取得 provider 的參考，避免 async gap 問題
    final provider = context.read<FoodListProvider>();

    // 導航至食品詳情頁面
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => FoodDetailScreen(
          food: food,
          foodRepository: foodRepository,
          imageProcessor: imageProcessor ?? ImageProcessorImpl(),
        ),
      ),
    );

    // 返回後重新載入食品清單以反映可能的變更
    provider.loadFoods();
  }

  /// 格式化保存期限資訊
  String _formatExpiryInfo() {
    final days = food.daysUntilExpiry;
    if (days < 0) {
      return '已過期 ${-days} 天';
    } else if (days == 0) {
      return '今天到期';
    } else if (days == 1) {
      return '明天到期';
    } else {
      return '還有 $days 天到期';
    }
  }

  /// 建立狀態指示器
  /// 
  /// Validates: Requirements 4.6
  Widget _buildStatusIndicator() {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: _getStatusColor(),
        shape: BoxShape.circle,
      ),
    );
  }

  /// 取得狀態對應的顏色
  /// 
  /// - 綠色：安全
  /// - 黃色：即將過期
  /// - 紅色：已過期
  /// 
  /// Validates: Requirements 4.6
  Color _getStatusColor() {
    switch (food.status) {
      case FoodStatus.safe:
        return Colors.green;
      case FoodStatus.warning:
        return Colors.orange;
      case FoodStatus.expired:
        return Colors.red;
    }
  }
}
