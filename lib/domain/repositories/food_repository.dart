import '../entities/food_item.dart';
import '../entities/food_category.dart';

/// 食品儲存庫介面
/// 
/// 定義食品資料的 CRUD 操作和查詢方法。
/// 此介面遵循 Clean Architecture 原則，將資料存取邏輯抽象化。
/// 
/// Validates: Requirements 6.1, 6.2, 7.2, 8.4
abstract class FoodRepository {
  /// 取得所有食品項目
  /// 
  /// 從本地資料庫載入所有食品項目。
  /// 
  /// Validates: Requirements 6.2
  Future<List<FoodItem>> getAllFoods();

  /// 根據 ID 取得食品項目
  /// 
  /// [id] 食品項目的唯一識別碼
  /// 
  /// 返回對應的 [FoodItem]，如果找不到則返回 null。
  Future<FoodItem?> getFoodById(int id);

  /// 新增食品項目
  /// 
  /// [food] 要新增的食品項目
  /// 
  /// 返回新增後的食品 ID。
  /// 
  /// Validates: Requirements 6.1
  Future<int> insertFood(FoodItem food);

  /// 更新食品項目
  /// 
  /// [food] 要更新的食品項目（必須包含有效的 id）
  /// 
  /// Validates: Requirements 6.1
  Future<void> updateFood(FoodItem food);

  /// 刪除食品項目
  /// 
  /// [id] 要刪除的食品項目 ID
  Future<void> deleteFood(int id);

  /// 批次刪除食品項目
  /// 
  /// [ids] 要刪除的食品項目 ID 列表
  /// 
  /// Validates: Requirements 8.4
  Future<void> deleteFoods(List<int> ids);

  /// 取得所有已過期的食品項目
  /// 
  /// 返回所有保存期限已過的食品項目。
  Future<List<FoodItem>> getExpiredFoods();

  /// 根據分類取得食品項目
  /// 
  /// [category] 要篩選的食品分類
  /// 
  /// 返回屬於指定分類的所有食品項目。
  /// 
  /// Validates: Requirements 7.2
  Future<List<FoodItem>> getFoodsByCategory(FoodCategory category);
}
