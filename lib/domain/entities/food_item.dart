import 'food_category.dart';
import 'food_status.dart';

/// 食品項目實體類別
/// 
/// 代表用戶記錄在 APP 中的單一食品，包含名稱、保存期限、照片等資訊。
/// 
/// [status] getter 會根據當前日期和保存期限自動計算食品狀態：
/// - 已過期 → [FoodStatus.expired]（紅色）
/// - 即將過期（距離保存期限 ≤ 預警天數）→ [FoodStatus.warning]（黃色）
/// - 安全 → [FoodStatus.safe]（綠色）
/// 
/// Validates: Requirements 4.6
class FoodItem {
  /// 食品 ID（資料庫主鍵，新建時為 null）
  final int? id;

  /// 食品名稱
  final String name;

  /// 照片路徑（可為空）
  final String? imagePath;

  /// 保存期限日期
  final DateTime expiryDate;

  /// 預警天數（預設為 3 天）
  final int warningDays;

  /// 食品分類名稱（字串形式，支援自訂分類）
  final String categoryName;

  /// 建立時間
  final DateTime createdAt;

  /// 建構子（使用分類名稱）
  const FoodItem({
    this.id,
    required this.name,
    this.imagePath,
    required this.expiryDate,
    this.warningDays = 3,
    required this.categoryName,
    required this.createdAt,
  });

  /// 向後兼容的建構子（使用 FoodCategory enum）
  factory FoodItem.fromCategory({
    int? id,
    required String name,
    String? imagePath,
    required DateTime expiryDate,
    int warningDays = 3,
    required FoodCategory category,
    required DateTime createdAt,
  }) {
    return FoodItem(
      id: id,
      name: name,
      imagePath: imagePath,
      expiryDate: expiryDate,
      warningDays: warningDays,
      categoryName: category.displayName,
      createdAt: createdAt,
    );
  }

  /// 取得對應的 FoodCategory（向後兼容）
  /// 如果分類名稱不在預設列表中，返回 other
  FoodCategory get category {
    for (final cat in FoodCategory.values) {
      if (cat.displayName == categoryName) {
        return cat;
      }
    }
    return FoodCategory.other;
  }

  /// 計算食品狀態
  /// 
  /// 根據當前日期和保存期限計算食品狀態：
  /// - 如果保存期限已過（daysUntilExpiry < 0），返回 [FoodStatus.expired]
  /// - 如果距離保存期限小於等於預警天數，返回 [FoodStatus.warning]
  /// - 否則返回 [FoodStatus.safe]
  /// 
  /// Validates: Requirements 4.6
  FoodStatus get status {
    final days = daysUntilExpiry;

    if (days < 0) return FoodStatus.expired;
    if (days <= warningDays) return FoodStatus.warning;
    return FoodStatus.safe;
  }

  /// 計算距離保存期限的天數
  /// 
  /// 正數表示還有幾天過期，負數表示已過期幾天
  /// 使用日期正規化（去除時間部分）確保計算準確
  int get daysUntilExpiry {
    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);
    final expiryOnly = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiryOnly.difference(todayOnly).inDays;
  }

  /// 複製並修改部分屬性
  FoodItem copyWith({
    int? id,
    String? name,
    String? imagePath,
    DateTime? expiryDate,
    int? warningDays,
    String? categoryName,
    FoodCategory? category,
    DateTime? createdAt,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      expiryDate: expiryDate ?? this.expiryDate,
      warningDays: warningDays ?? this.warningDays,
      categoryName: categoryName ?? (category?.displayName ?? this.categoryName),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FoodItem &&
        other.id == id &&
        other.name == name &&
        other.imagePath == imagePath &&
        other.expiryDate == expiryDate &&
        other.warningDays == warningDays &&
        other.categoryName == categoryName &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      name,
      imagePath,
      expiryDate,
      warningDays,
      categoryName,
      createdAt,
    );
  }

  @override
  String toString() {
    return 'FoodItem(id: $id, name: $name, imagePath: $imagePath, '
        'expiryDate: $expiryDate, warningDays: $warningDays, '
        'categoryName: $categoryName, createdAt: $createdAt, status: $status)';
  }
}
