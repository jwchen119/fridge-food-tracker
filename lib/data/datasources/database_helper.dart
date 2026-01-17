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
  static const int _databaseVersion = 1;

  // 資料表名稱
  static const String tableFoods = 'foods';

  // 欄位名稱
  static const String columnId = 'id';
  static const String columnName = 'name';
  static const String columnImagePath = 'image_path';
  static const String columnExpiryDate = 'expiry_date';
  static const String columnWarningDays = 'warning_days';
  static const String columnCategory = 'category';
  static const String columnCreatedAt = 'created_at';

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
  }

  /// 資料庫升級處理
  /// 
  /// 當資料庫版本升級時執行。目前版本為 1，無需升級邏輯。
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 未來版本升級時在此處理資料遷移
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
