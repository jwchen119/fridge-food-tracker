import 'package:sqflite/sqflite.dart';

import '../../domain/entities/food_item.dart';
import '../../domain/entities/food_category.dart';
import '../../domain/repositories/food_repository.dart';
import '../datasources/database_helper.dart';

/// 食品儲存庫實作類別
/// 
/// 實作 [FoodRepository] 介面，使用 SQLite 資料庫進行資料持久化。
/// 
/// Validates: Requirements 6.1, 6.2, 7.2, 8.4
class FoodRepositoryImpl implements FoodRepository {
  final DatabaseHelper _databaseHelper;

  /// 建構子
  /// 
  /// [databaseHelper] 資料庫輔助類別實例，用於資料庫操作
  FoodRepositoryImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper();

  /// 取得所有食品項目
  /// 
  /// 從本地資料庫載入所有食品項目。
  /// 
  /// Validates: Requirements 6.2
  @override
  Future<List<FoodItem>> getAllFoods() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableFoods,
      orderBy: '${DatabaseHelper.columnExpiryDate} ASC',
    );

    return maps.map((map) => _mapToFoodItem(map)).toList();
  }

  /// 根據 ID 取得食品項目
  /// 
  /// [id] 食品項目的唯一識別碼
  /// 
  /// 返回對應的 [FoodItem]，如果找不到則返回 null。
  @override
  Future<FoodItem?> getFoodById(int id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableFoods,
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return _mapToFoodItem(maps.first);
  }

  /// 新增食品項目
  /// 
  /// [food] 要新增的食品項目
  /// 
  /// 返回新增後的食品 ID。
  /// 
  /// Validates: Requirements 6.1
  @override
  Future<int> insertFood(FoodItem food) async {
    final db = await _databaseHelper.database;
    final id = await db.insert(
      DatabaseHelper.tableFoods,
      _foodItemToMap(food),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return id;
  }

  /// 更新食品項目
  /// 
  /// [food] 要更新的食品項目（必須包含有效的 id）
  /// 
  /// Validates: Requirements 6.1
  @override
  Future<void> updateFood(FoodItem food) async {
    if (food.id == null) {
      throw ArgumentError('Cannot update food item without id');
    }

    final db = await _databaseHelper.database;
    await db.update(
      DatabaseHelper.tableFoods,
      _foodItemToMap(food),
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [food.id],
    );
  }

  /// 刪除食品項目
  /// 
  /// [id] 要刪除的食品項目 ID
  @override
  Future<void> deleteFood(int id) async {
    final db = await _databaseHelper.database;
    await db.delete(
      DatabaseHelper.tableFoods,
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [id],
    );
  }

  /// 批次刪除食品項目
  /// 
  /// [ids] 要刪除的食品項目 ID 列表
  /// 
  /// Validates: Requirements 8.4
  @override
  Future<void> deleteFoods(List<int> ids) async {
    if (ids.isEmpty) {
      return;
    }

    final db = await _databaseHelper.database;
    final placeholders = ids.map((_) => '?').join(', ');
    await db.delete(
      DatabaseHelper.tableFoods,
      where: '${DatabaseHelper.columnId} IN ($placeholders)',
      whereArgs: ids,
    );
  }

  /// 取得所有已過期的食品項目
  /// 
  /// 返回所有保存期限已過的食品項目。
  @override
  Future<List<FoodItem>> getExpiredFoods() async {
    final db = await _databaseHelper.database;
    final now = DateTime.now();
    final todayString = _dateToString(DateTime(now.year, now.month, now.day));

    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableFoods,
      where: '${DatabaseHelper.columnExpiryDate} < ?',
      whereArgs: [todayString],
      orderBy: '${DatabaseHelper.columnExpiryDate} ASC',
    );

    return maps.map((map) => _mapToFoodItem(map)).toList();
  }

  /// 根據分類取得食品項目
  /// 
  /// [category] 要篩選的食品分類
  /// 
  /// 返回屬於指定分類的所有食品項目。
  /// 
  /// Validates: Requirements 7.2
  @override
  Future<List<FoodItem>> getFoodsByCategory(FoodCategory category) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableFoods,
      where: '${DatabaseHelper.columnCategory} = ?',
      whereArgs: [category.name],
      orderBy: '${DatabaseHelper.columnExpiryDate} ASC',
    );

    return maps.map((map) => _mapToFoodItem(map)).toList();
  }

  /// 將資料庫 Map 轉換為 FoodItem
  FoodItem _mapToFoodItem(Map<String, dynamic> map) {
    // 從資料庫讀取分類名稱，嘗試轉換為 displayName
    final categoryValue = map[DatabaseHelper.columnCategory] as String;
    String categoryName;
    
    // 檢查是否為舊格式（enum name）
    final matchedCategory = FoodCategory.values.where((c) => c.name == categoryValue);
    if (matchedCategory.isNotEmpty) {
      categoryName = matchedCategory.first.displayName;
    } else {
      // 新格式，直接使用分類名稱
      categoryName = categoryValue;
    }
    
    return FoodItem(
      id: map[DatabaseHelper.columnId] as int,
      name: map[DatabaseHelper.columnName] as String,
      imagePath: map[DatabaseHelper.columnImagePath] as String?,
      expiryDate: DateTime.parse(map[DatabaseHelper.columnExpiryDate] as String),
      warningDays: map[DatabaseHelper.columnWarningDays] as int,
      categoryName: categoryName,
      createdAt: DateTime.parse(map[DatabaseHelper.columnCreatedAt] as String),
    );
  }

  /// 將 FoodItem 轉換為資料庫 Map
  Map<String, dynamic> _foodItemToMap(FoodItem food) {
    return {
      if (food.id != null) DatabaseHelper.columnId: food.id,
      DatabaseHelper.columnName: food.name,
      DatabaseHelper.columnImagePath: food.imagePath,
      DatabaseHelper.columnExpiryDate: food.expiryDate.toIso8601String(),
      DatabaseHelper.columnWarningDays: food.warningDays,
      DatabaseHelper.columnCategory: food.categoryName,
      DatabaseHelper.columnCreatedAt: food.createdAt.toIso8601String(),
    };
  }

  /// 將 DateTime 轉換為 ISO 8601 日期字串（僅日期部分）
  String _dateToString(DateTime date) {
    return date.toIso8601String().split('T').first;
  }
}
