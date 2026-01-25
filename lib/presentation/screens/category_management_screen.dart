import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/custom_category.dart';
import '../../domain/entities/food_name_preset.dart';
import '../providers/category_provider.dart';

/// 分類管理頁面
/// 
/// 允許用戶：
/// - 查看所有分類
/// - 新增自訂分類
/// - 編輯分類（名稱、建議保存天數）
/// - 刪除自訂分類（系統分類不可刪除）
/// - 管理每個分類下的食品名稱詞條
class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() => _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('分類管理'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Consumer<CategoryProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(provider.errorMessage!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.loadAll(),
                    child: const Text('重試'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: provider.categories.length,
            itemBuilder: (context, index) {
              final category = provider.categories[index];
              return _CategoryTile(category: category);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCategoryDialog(context),
        tooltip: '新增分類',
        child: const Icon(Icons.add),
      ),
    );
  }

  /// 顯示新增分類對話框
  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final nameController = TextEditingController();
    int suggestedDays = 7;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('新增分類'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '分類名稱',
                      hintText: '例如：海鮮',
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('建議保存天數：'),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: suggestedDays > 1
                            ? () => setState(() => suggestedDays--)
                            : null,
                      ),
                      Text(
                        '$suggestedDays 天',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: suggestedDays < 365
                            ? () => setState(() => suggestedDays++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('新增'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && nameController.text.trim().isNotEmpty && context.mounted) {
      final provider = context.read<CategoryProvider>();
      final success = await provider.addCategory(
        nameController.text.trim(),
        suggestedDays,
      );
      
      if (!success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.errorMessage ?? '新增失敗')),
        );
      }
    }
  }
}

/// 分類項目 Widget
class _CategoryTile extends StatelessWidget {
  final CustomCategory category;

  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoryProvider>();
    final presets = provider.getPresetsForCategory(category.id ?? 0);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        leading: Icon(
          category.isSystem ? Icons.lock : Icons.folder,
          color: category.isSystem ? Colors.grey : Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          category.name,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '建議保存 ${category.suggestedDays} 天 · ${presets.length} 個詞條',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: category.isSystem
            ? null
            : PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showEditCategoryDialog(context, category);
                  } else if (value == 'delete') {
                    _showDeleteCategoryDialog(context, category);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit),
                        SizedBox(width: 8),
                        Text('編輯'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('刪除', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
        children: [
          // 詞條列表
          if (presets.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '尚無詞條，點擊下方按鈕新增',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: presets.map((preset) {
                return _PresetChip(
                  preset: preset,
                  categoryId: category.id!,
                );
              }).toList(),
            ),
          // 新增詞條按鈕
          Padding(
            padding: const EdgeInsets.all(8),
            child: OutlinedButton.icon(
              onPressed: () => _showAddPresetDialog(context, category),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('新增詞條'),
            ),
          ),
        ],
      ),
    );
  }

  /// 顯示編輯分類對話框
  Future<void> _showEditCategoryDialog(
    BuildContext context,
    CustomCategory category,
  ) async {
    final nameController = TextEditingController(text: category.name);
    int suggestedDays = category.suggestedDays;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('編輯分類'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '分類名稱',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('建議保存天數：'),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: suggestedDays > 1
                            ? () => setState(() => suggestedDays--)
                            : null,
                      ),
                      Text(
                        '$suggestedDays 天',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: suggestedDays < 365
                            ? () => setState(() => suggestedDays++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('儲存'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && nameController.text.trim().isNotEmpty && context.mounted) {
      final provider = context.read<CategoryProvider>();
      final updatedCategory = category.copyWith(
        name: nameController.text.trim(),
        suggestedDays: suggestedDays,
      );
      await provider.updateCategory(updatedCategory);
    }
  }

  /// 顯示刪除分類確認對話框
  Future<void> _showDeleteCategoryDialog(
    BuildContext context,
    CustomCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('刪除分類'),
          content: Text(
            '確定要刪除「${category.name}」分類嗎？\n\n'
            '此分類下的所有詞條也會一併刪除。\n'
            '此操作無法復原。',
          ),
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
      final provider = context.read<CategoryProvider>();
      await provider.deleteCategory(category.id!);
    }
  }

  /// 顯示新增詞條對話框
  Future<void> _showAddPresetDialog(
    BuildContext context,
    CustomCategory category,
  ) async {
    final controller = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('新增「${category.name}」詞條'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: '食品名稱',
              hintText: '例如：牛奶',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            onSubmitted: (_) => Navigator.pop(context, true),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('新增'),
            ),
          ],
        );
      },
    );

    if (result == true && controller.text.trim().isNotEmpty && context.mounted) {
      final provider = context.read<CategoryProvider>();
      final success = await provider.addPreset(
        category.id!,
        controller.text.trim(),
      );
      
      if (!success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.errorMessage ?? '新增失敗')),
        );
      }
    }
  }
}

/// 詞條 Chip Widget
class _PresetChip extends StatelessWidget {
  final FoodNamePreset preset;
  final int categoryId;

  const _PresetChip({
    required this.preset,
    required this.categoryId,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Chip(
        label: Text(preset.name),
        deleteIcon: const Icon(Icons.close, size: 18),
        onDeleted: () => _showDeletePresetDialog(context),
      ),
    );
  }

  Future<void> _showDeletePresetDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('刪除詞條'),
          content: Text('確定要刪除「${preset.name}」嗎？'),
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
      final provider = context.read<CategoryProvider>();
      await provider.deletePreset(preset.id!, categoryId);
    }
  }
}
