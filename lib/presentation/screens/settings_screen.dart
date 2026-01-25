import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/notification_service_impl.dart';
import '../../data/services/settings_service.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/services/notification_service.dart';
import '../providers/food_list_provider.dart';
import '../providers/settings_provider.dart';
import 'category_management_screen.dart';

/// 設定頁面
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('設定'),
      ),
      body: ListView(
        children: [
          _buildSectionHeader('通知設定'),
          _buildNotificationEnabledTile(context),
          _buildNotificationTimeTile(context),
          const Divider(),
          _buildSectionHeader('分類與詞條'),
          _buildCategoryManagementTile(context),
          const Divider(),
          _buildSectionHeader('預設值設定'),
          _buildDefaultWarningDaysTile(context),
          const Divider(),
          _buildSectionHeader('顯示設定'),
          _buildThemeModeTile(context),
          _buildSortByTile(context),
          _buildSortOrderTile(context),
          const Divider(),
          _buildSectionHeader('資料管理'),
          _buildClearExpiredTile(context),
          _buildClearAllDataTile(context),
          const Divider(),
          _buildSectionHeader('關於'),
          _buildVersionTile(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  /// 建立分類管理入口
  Widget _buildCategoryManagementTile(BuildContext context) {
    return ListTile(
      title: const Text('管理分類與詞條'),
      subtitle: const Text('新增自訂分類、管理快速輸入詞條'),
      leading: const Icon(Icons.category),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const CategoryManagementScreen(),
          ),
        );
      },
    );
  }

  Widget _buildNotificationEnabledTile(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return SwitchListTile(
          title: const Text('啟用通知'),
          subtitle: const Text('每日提醒即將過期的食品'),
          value: settings.notificationEnabled,
          onChanged: (value) async {
            await settings.setNotificationEnabled(value);
            // 重新排程通知
            if (context.mounted) {
              final notificationService = context.read<NotificationService>() as NotificationServiceImpl;
              await notificationService.scheduleExpiryCheckWithSettings(
                settings.notificationTime.hour,
                settings.notificationTime.minute,
                value,
              );
            }
          },
        );
      },
    );
  }

  Widget _buildNotificationTimeTile(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        final time = settings.notificationTime;
        final timeString = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        
        return ListTile(
          title: const Text('通知時間'),
          subtitle: Text(timeString),
          trailing: const Icon(Icons.access_time),
          enabled: settings.notificationEnabled,
          onTap: settings.notificationEnabled
              ? () => _showTimePicker(context, settings)
              : null,
        );
      },
    );
  }

  Future<void> _showTimePicker(BuildContext context, SettingsProvider settings) async {
    final currentTime = settings.notificationTime;
    final newTime = await showTimePicker(
      context: context,
      initialTime: currentTime,
      helpText: '選擇通知時間',
      cancelText: '取消',
      confirmText: '確定',
    );
    
    if (newTime != null) {
      await settings.setNotificationTime(newTime);
      // 重新排程通知
      if (context.mounted) {
        final notificationService = context.read<NotificationService>() as NotificationServiceImpl;
        await notificationService.scheduleExpiryCheckWithSettings(
          newTime.hour,
          newTime.minute,
          settings.notificationEnabled,
        );
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('通知時間已設定為 ${newTime.hour.toString().padLeft(2, '0')}:${newTime.minute.toString().padLeft(2, '0')}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Widget _buildDefaultWarningDaysTile(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return ListTile(
          title: const Text('預設預警天數'),
          subtitle: Text('${settings.defaultWarningDays} 天'),
          trailing: const Icon(Icons.edit),
          onTap: () => _showWarningDaysDialog(context, settings),
        );
      },
    );
  }

  Future<void> _showWarningDaysDialog(BuildContext context, SettingsProvider settings) async {
    int selectedDays = settings.defaultWarningDays;
    
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('預設預警天數'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('新增食品時的預設預警天數'),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: selectedDays > 1
                            ? () => setState(() => selectedDays--)
                            : null,
                      ),
                      Text(
                        '$selectedDays 天',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: selectedDays < 14
                            ? () => setState(() => selectedDays++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, selectedDays),
                  child: const Text('確定'),
                ),
              ],
            );
          },
        );
      },
    );
    
    if (result != null) {
      await settings.setDefaultWarningDays(result);
    }
  }

  Widget _buildSortByTile(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return ListTile(
          title: const Text('排序方式'),
          subtitle: Text(settings.sortBy.displayName),
          trailing: const Icon(Icons.sort),
          onTap: () => _showSortByDialog(context, settings),
        );
      },
    );
  }

  Widget _buildThemeModeTile(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return ListTile(
          title: const Text('主題模式'),
          subtitle: Text(settings.themeMode.displayName),
          leading: Icon(
            settings.themeMode == AppThemeMode.dark
                ? Icons.dark_mode
                : settings.themeMode == AppThemeMode.light
                    ? Icons.light_mode
                    : Icons.brightness_auto,
          ),
          onTap: () => _showThemeModeDialog(context, settings),
        );
      },
    );
  }

  Future<void> _showThemeModeDialog(BuildContext context, SettingsProvider settings) async {
    final result = await showDialog<AppThemeMode>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('選擇主題模式'),
          children: AppThemeMode.values.map((mode) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(context, mode),
              child: Row(
                children: [
                  if (settings.themeMode == mode)
                    const Icon(Icons.check, color: Colors.blue)
                  else
                    const SizedBox(width: 24),
                  const SizedBox(width: 8),
                  Icon(
                    mode == AppThemeMode.dark
                        ? Icons.dark_mode
                        : mode == AppThemeMode.light
                            ? Icons.light_mode
                            : Icons.brightness_auto,
                  ),
                  const SizedBox(width: 8),
                  Text(mode.displayName),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
    
    if (result != null) {
      await settings.setThemeMode(result);
    }
  }

  Future<void> _showSortByDialog(BuildContext context, SettingsProvider settings) async {
    final result = await showDialog<SortBy>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('選擇排序方式'),
          children: SortBy.values.map((sortBy) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(context, sortBy),
              child: Row(
                children: [
                  if (settings.sortBy == sortBy)
                    const Icon(Icons.check, color: Colors.blue)
                  else
                    const SizedBox(width: 24),
                  const SizedBox(width: 8),
                  Text(sortBy.displayName),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
    
    if (result != null) {
      await settings.setSortBy(result);
      // 通知食品清單重新整理以套用新排序
      if (context.mounted) {
        context.read<FoodListProvider>().onSortSettingsChanged();
      }
    }
  }

  Widget _buildSortOrderTile(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return ListTile(
          title: const Text('排序順序'),
          subtitle: Text(settings.sortOrder.displayName),
          trailing: Icon(
            settings.sortOrder == SortOrder.ascending
                ? Icons.arrow_upward
                : Icons.arrow_downward,
          ),
          onTap: () => _showSortOrderDialog(context, settings),
        );
      },
    );
  }

  Future<void> _showSortOrderDialog(BuildContext context, SettingsProvider settings) async {
    final result = await showDialog<SortOrder>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('選擇排序順序'),
          children: SortOrder.values.map((sortOrder) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(context, sortOrder),
              child: Row(
                children: [
                  if (settings.sortOrder == sortOrder)
                    const Icon(Icons.check, color: Colors.blue)
                  else
                    const SizedBox(width: 24),
                  const SizedBox(width: 8),
                  Text(sortOrder.displayName),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
    
    if (result != null) {
      await settings.setSortOrder(result);
      // 通知食品清單重新整理以套用新排序
      if (context.mounted) {
        context.read<FoodListProvider>().onSortSettingsChanged();
      }
    }
  }

  Widget _buildClearExpiredTile(BuildContext context) {
    return ListTile(
      title: const Text('清除所有已過期食品'),
      subtitle: const Text('刪除所有已過期的食品項目'),
      leading: const Icon(Icons.delete_sweep, color: Colors.orange),
      onTap: () => _showClearExpiredDialog(context),
    );
  }

  Future<void> _showClearExpiredDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('清除已過期食品'),
          content: const Text('確定要刪除所有已過期的食品嗎？此操作無法復原。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('刪除'),
            ),
          ],
        );
      },
    );
    
    if (confirmed == true && context.mounted) {
      final repository = context.read<FoodRepository>();
      final foods = await repository.getAllFoods();
      int deletedCount = 0;
      
      for (final food in foods) {
        if (food.status.name == 'expired' && food.id != null) {
          await repository.deleteFood(food.id!);
          deletedCount++;
        }
      }
      
      if (context.mounted) {
        // 重新載入食品清單
        context.read<FoodListProvider>().loadFoods();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('已刪除 $deletedCount 個過期食品'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Widget _buildClearAllDataTile(BuildContext context) {
    return ListTile(
      title: const Text('清除所有資料'),
      subtitle: const Text('刪除所有食品和設定'),
      leading: const Icon(Icons.delete_forever, color: Colors.red),
      onTap: () => _showClearAllDataDialog(context),
    );
  }

  Future<void> _showClearAllDataDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('清除所有資料'),
          content: const Text(
            '確定要刪除所有資料嗎？\n\n'
            '這將會刪除：\n'
            '• 所有食品項目\n'
            '• 所有設定\n\n'
            '此操作無法復原！',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('全部刪除'),
            ),
          ],
        );
      },
    );
    
    if (confirmed == true && context.mounted) {
      final repository = context.read<FoodRepository>();
      final settingsService = context.read<SettingsService>();
      final foods = await repository.getAllFoods();
      
      for (final food in foods) {
        if (food.id != null) {
          await repository.deleteFood(food.id!);
        }
      }
      
      // 清除設定
      await settingsService.clearAllSettings();
      
      if (context.mounted) {
        // 重新載入食品清單
        context.read<FoodListProvider>().loadFoods();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('所有資料已清除'),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Widget _buildVersionTile() {
    return const ListTile(
      title: Text('版本'),
      subtitle: Text('1.2.0'),
      leading: Icon(Icons.info_outline),
    );
  }
}
