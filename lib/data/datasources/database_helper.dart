import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

/// 資料庫輔助類別
/// 
/// 負責管理 SQLite 資料庫的初始化和連接。
/// 使用單例模式確保整個應用程式只有一個資料庫實例。
/// 
/// Validates: Requirements 6.3
class DatabaseHelper {
  static const String _databaseName = 'fridge_food_tracker.db';
  static const int _databaseVersion = 2; // 升級版本以支援自訂分類

  // 資料表名稱
  static const String tableFoods = 'foods';
  static const String tableCategories = 'categories';
  static const String tableFoodNamePresets = 'food_name_presets';

  // foods 欄位名稱
  static const String columnId = 'id';
  static const String columnName = 'name';
  static const String columnImagePath = 'image_path';
  static const String columnExpiryDate = 'expiry_date';
  static const String columnWarningDays = 'warning_days';
  static const String columnCategory = 'category';
  static const String columnCreatedAt = 'created_at';

  // categories 欄位名稱
  static const String columnSuggestedDays = 'suggested_days';
  static const String columnIsSystem = 'is_system';

  // food_name_presets 欄位名稱
  static const String columnCategoryId = 'category_id';

  // 單例實例
  static DatabaseHelper? _instance;
  static Database? _database;

  /// 私有建構子
  DatabaseHelper._internal();

  /// 取得單例實例
  factory DatabaseHelper() {
    _instance ??= DatabaseHelper._internal();
    return _instance!;
  }

  /// 取得資料庫實例
  /// 
  /// 如果資料庫尚未初始化，會先進行初始化。
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// 初始化資料庫
  /// 
  /// 在應用程式專屬目錄中建立資料庫檔案。
  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// 建立資料表
  /// 
  /// 建立 foods 資料表，包含以下欄位：
  /// - id: 主鍵，自動遞增
  /// - name: 食品名稱，不可為空
  /// - image_path: 照片路徑，可為空
  /// - expiry_date: 保存期限（ISO 8601 格式）
  /// - warning_days: 預警天數，預設 3
  /// - category: 食品分類
  /// - created_at: 建立時間（ISO 8601 格式）
  Future<void> _onCreate(Database db, int version) async {
    // 建立食品資料表
    await db.execute('''
      CREATE TABLE $tableFoods (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnName TEXT NOT NULL,
        $columnImagePath TEXT,
        $columnExpiryDate TEXT NOT NULL,
        $columnWarningDays INTEGER NOT NULL DEFAULT 3,
        $columnCategory TEXT NOT NULL,
        $columnCreatedAt TEXT NOT NULL
      )
    ''');

    // 建立分類資料表
    await db.execute('''
      CREATE TABLE $tableCategories (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnName TEXT NOT NULL UNIQUE,
        $columnSuggestedDays INTEGER NOT NULL DEFAULT 7,
        $columnCreatedAt TEXT NOT NULL,
        $columnIsSystem INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // 建立食品名稱預設詞條資料表
    await db.execute('''
      CREATE TABLE $tableFoodNamePresets (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnCategoryId INTEGER NOT NULL,
        $columnName TEXT NOT NULL,
        $columnCreatedAt TEXT NOT NULL,
        FOREIGN KEY ($columnCategoryId) REFERENCES $tableCategories($columnId) ON DELETE CASCADE
      )
    ''');

    // 插入系統預設分類
    await _insertDefaultCategories(db);
  }

  /// 插入系統預設分類
  Future<void> _insertDefaultCategories(Database db) async {
    final now = DateTime.now().toIso8601String();
    final defaultCategories = [
      {'name': '肉類', 'suggested_days': 3, 'is_system': 1},
      {'name': '蔬果', 'suggested_days': 7, 'is_system': 1},
      {'name': '乳製品', 'suggested_days': 7, 'is_system': 1},
      {'name': '冷凍食品', 'suggested_days': 30, 'is_system': 1},
      {'name': '調味料', 'suggested_days': 90, 'is_system': 1},
      {'name': '其他', 'suggested_days': 7, 'is_system': 1},
    ];

    for (final category in defaultCategories) {
      await db.insert(tableCategories, {
        ...category,
        'created_at': now,
      });
    }

    // 插入預設詞條
    final defaultPresets = {
      '肉類': ['牛肉', '豬肉', '雞肉', '羊肉', '魚肉', '蝦', '絞肉'],
      '蔬果': ['蘋果', '香蕉', '番茄', '高麗菜', '紅蘿蔔', '洋蔥', '青椒'],
      '乳製品': ['牛奶', '優格', '起司', '奶油', '鮮奶油'],
      '冷凍食品': ['水餃', '冰淇淋', '冷凍蔬菜', '冷凍肉品'],
      '調味料': ['醬油', '鹽', '糖', '醋', '味精', '胡椒'],
    };

    // 取得分類 ID
    final categories = await db.query(tableCategories);
    final categoryIdMap = <String, int>{};
    for (final cat in categories) {
      categoryIdMap[cat['name'] as String] = cat['id'] as int;
    }

    // 插入預設詞條
    for (final entry in defaultPresets.entries) {
      final categoryId = categoryIdMap[entry.key];
      if (categoryId != null) {
        for (final presetName in entry.value) {
          await db.insert(tableFoodNamePresets, {
            'category_id': categoryId,
            'name': presetName,
            'created_at': now,
          });
        }
      }
    }
  }

  /// 資料庫升級處理
  /// 
  /// 當資料庫版本升級時執行。
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // 從版本 1 升級到版本 2：新增分類和詞條資料表
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableCategories (
          $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
          $columnName TEXT NOT NULL UNIQUE,
          $columnSuggestedDays INTEGER NOT NULL DEFAULT 7,
          $columnCreatedAt TEXT NOT NULL,
          $columnIsSystem INTEGER NOT NULL DEFAULT 0
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableFoodNamePresets (
          $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
          $columnCategoryId INTEGER NOT NULL,
          $columnName TEXT NOT NULL,
          $columnCreatedAt TEXT NOT NULL,
          FOREIGN KEY ($columnCategoryId) REFERENCES $tableCategories($columnId) ON DELETE CASCADE
        )
      ''');

      // 插入系統預設分類
      await _insertDefaultCategories(db);
    }
  }

  /// 關閉資料庫連接
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  /// 重置資料庫（僅用於測試）
  /// 
  /// 刪除並重新建立資料庫。
  Future<void> resetDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);
    
    await deleteDatabase(path);
    _database = await _initDatabase();
  }
}
