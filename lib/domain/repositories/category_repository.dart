import '../entities/custom_category.dart';
import '../entities/food_name_preset.dart';

/// 分類儲存庫介面
/// 
/// 定義分類和食品名稱預設詞條的 CRUD 操作
abstract class CategoryRepository {
  // ===== 分類操作 =====

  /// 取得所有分類
  Future<List<CustomCategory>> getAllCategories();

  /// 根據 ID 取得分類
  Future<CustomCategory?> getCategoryById(int id);

  /// 新增分類
  Future<int> insertCategory(CustomCategory category);

  /// 更新分類
  Future<void> updateCategory(CustomCategory category);

  /// 刪除分類（同時刪除該分類下的所有詞條）
  Future<void> deleteCategory(int id);

  // ===== 食品名稱預設詞條操作 =====

  /// 取得指定分類下的所有詞條
  Future<List<FoodNamePreset>> getPresetsByCategory(int categoryId);

  /// 取得所有詞條
  Future<List<FoodNamePreset>> getAllPresets();

  /// 新增詞條
  Future<int> insertPreset(FoodNamePreset preset);

  /// 更新詞條
  Future<void> updatePreset(FoodNamePreset preset);

  /// 刪除詞條
  Future<void> deletePreset(int id);

  /// 批次新增詞條
  Future<void> insertPresets(List<FoodNamePreset> presets);
}
