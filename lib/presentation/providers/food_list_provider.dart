import 'package:flutter/foundation.dart';

import '../../data/services/settings_service.dart';
import '../../domain/entities/food_item.dart';
import '../../domain/entities/food_category.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/services/image_processor.dart';

/// 食品清單狀態管理 Provider
/// 
/// 管理食品清單的狀態，包括載入、篩選、排序和多選功能。
/// 
/// Validates: Requirements 4.1, 7.2, 8.1, 8.2, 8.3, 8.4
class FoodListProvider extends ChangeNotifier {
  final FoodRepository _repository;
  final ImageProcessor? _imageProcessor;
  SettingsService? _settingsService;

  /// 所有食品項目（未篩選）
  List<FoodItem> _allFoods = [];

  /// 目前選擇的分類篩選（null 表示顯示全部）
  FoodCategory? _selectedCategory;

  /// 是否正在載入
  bool _isLoading = false;

  /// 錯誤訊息
  String? _errorMessage;

  /// 是否處於多選模式
  /// 
  /// Validates: Requirements 8.1, 8.2
  bool _isMultiSelectMode = false;

  /// 選中的食品 ID 集合
  /// 
  /// Validates: Requirements 8.2
  final Set<int> _selectedIds = {};

  /// 建構子
  FoodListProvider({
    required FoodRepository repository,
    ImageProcessor? imageProcessor,
    SettingsService? settingsService,
  })  : _repository = repository,
        _imageProcessor = imageProcessor,
        _settingsService = settingsService;

  /// 設定 SettingsService（用於延遲注入）
  void setSettingsService(SettingsService service) {
    _settingsService = service;
  }

  /// 通知排序設定已變更，重新整理清單
  void onSortSettingsChanged() {
    notifyListeners();
  }

  /// 取得篩選後的食品清單（根據設定排序）
  /// 
  /// Validates: Requirements 4.1
  List<FoodItem> get foods {
    List<FoodItem> filtered = _selectedCategory == null
        ? List.from(_allFoods)
        : _allFoods.where((f) => f.category == _selectedCategory).toList();

    // 根據設定排序
    _sortFoods(filtered);
    return filtered;
  }

  /// 根據設定排序食品清單
  void _sortFoods(List<FoodItem> list) {
    final sortBy = _settingsService?.sortBy ?? SortBy.expiryDate;
    final sortOrder = _settingsService?.sortOrder ?? SortOrder.ascending;
    
    int Function(FoodItem, FoodItem) comparator;
    
    switch (sortBy) {
      case SortBy.expiryDate:
        comparator = (a, b) => a.expiryDate.compareTo(b.expiryDate);
        break;
      case SortBy.name:
        comparator = (a, b) => a.name.compareTo(b.name);
        break;
      case SortBy.category:
        comparator = (a, b) => a.category.displayName.compareTo(b.category.displayName);
        break;
      case SortBy.createdAt:
        comparator = (a, b) => a.createdAt.compareTo(b.createdAt);
        break;
    }
    
    list.sort((a, b) {
      final result = comparator(a, b);
      return sortOrder == SortOrder.ascending ? result : -result;
    });
  }

  /// 取得目前選擇的分類
  FoodCategory? get selectedCategory => _selectedCategory;

  /// 是否正在載入
  bool get isLoading => _isLoading;

  /// 錯誤訊息
  String? get errorMessage => _errorMessage;

  /// 是否處於多選模式
  /// 
  /// Validates: Requirements 8.1, 8.2
  bool get isMultiSelectMode => _isMultiSelectMode;

  /// 選中的食品 ID 集合
  /// 
  /// Validates: Requirements 8.2
  Set<int> get selectedIds => Set.unmodifiable(_selectedIds);

  /// 選中的食品數量
  /// 
  /// Validates: Requirements 8.3
  int get selectedCount => _selectedIds.length;

  /// 取得選中的食品項目列表
  List<FoodItem> get selectedFoods =>
      _allFoods.where((f) => f.id != null && _selectedIds.contains(f.id)).toList();

  /// 載入所有食品
  /// 
  /// Validates: Requirements 4.1
  Future<void> loadFoods() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _allFoods = await _repository.getAllFoods();
    } catch (e) {
      _errorMessage = '載入食品清單失敗：$e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 設定分類篩選
  /// 
  /// [category] 要篩選的分類，null 表示顯示全部
  /// 
  /// Validates: Requirements 7.2
  void setCategory(FoodCategory? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  /// 刪除食品
  Future<void> deleteFood(int id) async {
    try {
      await _repository.deleteFood(id);
      _allFoods.removeWhere((f) => f.id == id);
      notifyListeners();
    } catch (e) {
      _errorMessage = '刪除食品失敗：$e';
      notifyListeners();
    }
  }

  /// 重新整理食品清單
  Future<void> refresh() async {
    await loadFoods();
  }

  /// 進入多選模式
  /// 
  /// [initialId] 可選的初始選中食品 ID（長按時選中該項目）
  /// 
  /// Validates: Requirements 8.1
  void enterMultiSelectMode({int? initialId}) {
    _isMultiSelectMode = true;
    _selectedIds.clear();
    if (initialId != null) {
      _selectedIds.add(initialId);
    }
    notifyListeners();
  }

  /// 退出多選模式
  /// 
  /// Validates: Requirements 8.1
  void exitMultiSelectMode() {
    _isMultiSelectMode = false;
    _selectedIds.clear();
    notifyListeners();
  }

  /// 切換食品的選中狀態
  /// 
  /// [id] 食品項目 ID
  /// 
  /// Validates: Requirements 8.2
  void toggleSelection(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  /// 檢查食品是否被選中
  /// 
  /// [id] 食品項目 ID
  /// 
  /// Validates: Requirements 8.2
  bool isSelected(int id) => _selectedIds.contains(id);

  /// 全選所有食品
  void selectAll() {
    for (final food in foods) {
      if (food.id != null) {
        _selectedIds.add(food.id!);
      }
    }
    notifyListeners();
  }

  /// 取消全選
  void deselectAll() {
    _selectedIds.clear();
    notifyListeners();
  }

  /// 批次刪除選中的食品
  /// 
  /// 刪除所有選中的食品項目及其相關照片。
  /// 
  /// Validates: Requirements 8.3, 8.4
  Future<bool> deleteSelectedFoods() async {
    if (_selectedIds.isEmpty) return false;

    try {
      // 取得選中的食品項目以便刪除照片
      final selectedFoods = _allFoods
          .where((f) => f.id != null && _selectedIds.contains(f.id))
          .toList();

      // 刪除照片
      if (_imageProcessor != null) {
        for (final food in selectedFoods) {
          if (food.imagePath != null && food.imagePath!.isNotEmpty) {
            try {
              await _imageProcessor.deleteImage(food.imagePath!);
            } catch (e) {
              // 照片刪除失敗不影響食品刪除
              debugPrint('刪除照片失敗: $e');
            }
          }
        }
      }

      // 批次刪除食品
      await _repository.deleteFoods(_selectedIds.toList());

      // 更新本地狀態
      _allFoods.removeWhere((f) => f.id != null && _selectedIds.contains(f.id));
      
      // 退出多選模式
      exitMultiSelectMode();
      
      return true;
    } catch (e) {
      _errorMessage = '批次刪除失敗：$e';
      notifyListeners();
      return false;
    }
  }

  /// 取得所有已過期的食品項目
  /// 
  /// 返回所有保存期限已過的食品項目。
  /// 
  /// Validates: Requirements 8.6
  Future<List<FoodItem>> getExpiredFoods() async {
    try {
      return await _repository.getExpiredFoods();
    } catch (e) {
      _errorMessage = '取得過期食品失敗：$e';
      notifyListeners();
      return [];
    }
  }

  /// 清除所有過期食品
  /// 
  /// 刪除所有已過期的食品項目及其相關照片。
  /// 
  /// Validates: Requirements 8.5, 8.6, 8.7
  Future<bool> clearAllExpiredFoods() async {
    try {
      // 取得所有過期食品
      final expiredFoods = await _repository.getExpiredFoods();
      
      if (expiredFoods.isEmpty) {
        return true; // 沒有過期食品，視為成功
      }

      // 收集過期食品的 ID
      final expiredIds = expiredFoods
          .where((f) => f.id != null)
          .map((f) => f.id!)
          .toList();

      if (expiredIds.isEmpty) {
        return true;
      }

      // 刪除照片
      if (_imageProcessor != null) {
        for (final food in expiredFoods) {
          if (food.imagePath != null && food.imagePath!.isNotEmpty) {
            try {
              await _imageProcessor.deleteImage(food.imagePath!);
            } catch (e) {
              // 照片刪除失敗不影響食品刪除
              debugPrint('刪除過期食品照片失敗: $e');
            }
          }
        }
      }

      // 批次刪除過期食品
      await _repository.deleteFoods(expiredIds);

      // 更新本地狀態
      _allFoods.removeWhere((f) => f.id != null && expiredIds.contains(f.id));
      notifyListeners();
      
      return true;
    } catch (e) {
      _errorMessage = '清除過期食品失敗：$e';
      notifyListeners();
      return false;
    }
  }
}
