import 'package:sqflite/sqflite.dart';

import '../../domain/entities/custom_category.dart';
import '../../domain/entities/food_name_preset.dart';
import '../../domain/repositories/category_repository.dart';
import '../datasources/database_helper.dart';

/// 分類儲存庫實作
class CategoryRepositoryImpl implements CategoryRepository {
  final DatabaseHelper _databaseHelper;

  CategoryRepositoryImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper();

  // ===== 分類操作 =====

  @override
  Future<List<CustomCategory>> getAllCategories() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableCategories,
      orderBy: '${DatabaseHelper.columnIsSystem} DESC, ${DatabaseHelper.columnCreatedAt} ASC',
    );
    return maps.map((map) => CustomCategory.fromMap(map)).toList();
  }

  @override
  Future<CustomCategory?> getCategoryById(int id) async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableCategories,
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return CustomCategory.fromMap(maps.first);
  }

  @override
  Future<int> insertCategory(CustomCategory category) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableCategories,
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateCategory(CustomCategory category) async {
    if (category.id == null) {
      throw ArgumentError('Category ID cannot be null for update');
    }
    final db = await _databaseHelper.database;
    await db.update(
      DatabaseHelper.tableCategories,
      category.toMap(),
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [category.id],
    );
  }

  @override
  Future<void> deleteCategory(int id) async {
    final db = await _databaseHelper.database;
    // 先刪除該分類下的所有詞條
    await db.delete(
      DatabaseHelper.tableFoodNamePresets,
      where: '${DatabaseHelper.columnCategoryId} = ?',
      whereArgs: [id],
    );
    // 再刪除分類
    await db.delete(
      DatabaseHelper.tableCategories,
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [id],
    );
  }

  // ===== 食品名稱預設詞條操作 =====

  @override
  Future<List<FoodNamePreset>> getPresetsByCategory(int categoryId) async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableFoodNamePresets,
      where: '${DatabaseHelper.columnCategoryId} = ?',
      whereArgs: [categoryId],
      orderBy: '${DatabaseHelper.columnName} ASC',
    );
    return maps.map((map) => FoodNamePreset.fromMap(map)).toList();
  }

  @override
  Future<List<FoodNamePreset>> getAllPresets() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableFoodNamePresets,
      orderBy: '${DatabaseHelper.columnCategoryId} ASC, ${DatabaseHelper.columnName} ASC',
    );
    return maps.map((map) => FoodNamePreset.fromMap(map)).toList();
  }

  @override
  Future<int> insertPreset(FoodNamePreset preset) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableFoodNamePresets,
      preset.toMap(),
    );
  }

  @override
  Future<void> updatePreset(FoodNamePreset preset) async {
    if (preset.id == null) {
      throw ArgumentError('Preset ID cannot be null for update');
    }
    final db = await _databaseHelper.database;
    await db.update(
      DatabaseHelper.tableFoodNamePresets,
      preset.toMap(),
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [preset.id],
    );
  }

  @override
  Future<void> deletePreset(int id) async {
    final db = await _databaseHelper.database;
    await db.delete(
      DatabaseHelper.tableFoodNamePresets,
      where: '${DatabaseHelper.columnId} = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> insertPresets(List<FoodNamePreset> presets) async {
    final db = await _databaseHelper.database;
    final batch = db.batch();
    for (final preset in presets) {
      batch.insert(DatabaseHelper.tableFoodNamePresets, preset.toMap());
    }
    await batch.commit(noResult: true);
  }
}
