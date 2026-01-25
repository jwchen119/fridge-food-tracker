import 'package:flutter/foundation.dart';

import '../../domain/entities/custom_category.dart';
import '../../domain/entities/food_name_preset.dart';
import '../../domain/repositories/category_repository.dart';

/// 分類管理 Provider
/// 
/// 管理自訂分類和食品名稱預設詞條的狀態
class CategoryProvider extends ChangeNotifier {
  final CategoryRepository _repository;

  /// 所有分類
  List<CustomCategory> _categories = [];

  /// 所有詞條（按分類分組）
  Map<int, List<FoodNamePreset>> _presetsByCategory = {};

  /// 是否正在載入
  bool _isLoading = false;

  /// 錯誤訊息
  String? _errorMessage;

  CategoryProvider({required CategoryRepository repository})
      : _repository = repository;

  // ===== Getters =====

  List<CustomCategory> get categories => _categories;
  Map<int, List<FoodNamePreset>> get presetsByCategory => _presetsByCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// 取得指定分類下的詞條
  List<FoodNamePreset> getPresetsForCategory(int categoryId) {
    return _presetsByCategory[categoryId] ?? [];
  }

  /// 根據分類名稱取得分類
  CustomCategory? getCategoryByName(String name) {
    try {
      return _categories.firstWhere((c) => c.name == name);
    } catch (_) {
      return null;
    }
  }

  // ===== 載入資料 =====

  /// 載入所有分類和詞條
  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _categories = await _repository.getAllCategories();
      
      // 載入每個分類的詞條
      _presetsByCategory = {};
      for (final category in _categories) {
        if (category.id != null) {
          final presets = await _repository.getPresetsByCategory(category.id!);
          _presetsByCategory[category.id!] = presets;
        }
      }
    } catch (e) {
      _errorMessage = '載入分類失敗：$e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ===== 分類操作 =====

  /// 新增分類
  Future<bool> addCategory(String name, int suggestedDays) async {
    try {
      // 檢查名稱是否重複
      if (_categories.any((c) => c.name == name)) {
        _errorMessage = '分類名稱已存在';
        notifyListeners();
        return false;
      }

      final category = CustomCategory(
        name: name,
        suggestedDays: suggestedDays,
        createdAt: DateTime.now(),
        isSystem: false,
      );

      final id = await _repository.insertCategory(category);
      final newCategory = category.copyWith(id: id);
      _categories.add(newCategory);
      _presetsByCategory[id] = [];
      
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = '新增分類失敗：$e';
      notifyListeners();
      return false;
    }
  }

  /// 更新分類
  Future<bool> updateCategory(CustomCategory category) async {
    try {
      await _repository.updateCategory(category);
      
      final index = _categories.indexWhere((c) => c.id == category.id);
      if (index != -1) {
        _categories[index] = category;
      }
      
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = '更新分類失敗：$e';
      notifyListeners();
      return false;
    }
  }

  /// 刪除分類
  Future<bool> deleteCategory(int id) async {
    try {
      // 檢查是否為系統分類
      final category = _categories.firstWhere((c) => c.id == id);
      if (category.isSystem) {
        _errorMessage = '無法刪除系統預設分類';
        notifyListeners();
        return false;
      }

      await _repository.deleteCategory(id);
      _categories.removeWhere((c) => c.id == id);
      _presetsByCategory.remove(id);
      
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = '刪除分類失敗：$e';
      notifyListeners();
      return false;
    }
  }

  // ===== 詞條操作 =====

  /// 新增詞條
  Future<bool> addPreset(int categoryId, String name) async {
    try {
      // 檢查名稱是否重複
      final existingPresets = _presetsByCategory[categoryId] ?? [];
      if (existingPresets.any((p) => p.name == name)) {
        _errorMessage = '此分類下已有相同名稱的詞條';
        notifyListeners();
        return false;
      }

      final preset = FoodNamePreset(
        categoryId: categoryId,
        name: name,
        createdAt: DateTime.now(),
      );

      final id = await _repository.insertPreset(preset);
      final newPreset = preset.copyWith(id: id);
      
      if (_presetsByCategory[categoryId] == null) {
        _presetsByCategory[categoryId] = [];
      }
      _presetsByCategory[categoryId]!.add(newPreset);
      
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = '新增詞條失敗：$e';
      notifyListeners();
      return false;
    }
  }

  /// 刪除詞條
  Future<bool> deletePreset(int id, int categoryId) async {
    try {
      await _repository.deletePreset(id);
      _presetsByCategory[categoryId]?.removeWhere((p) => p.id == id);
      
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = '刪除詞條失敗：$e';
      notifyListeners();
      return false;
    }
  }

  /// 清除錯誤訊息
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
