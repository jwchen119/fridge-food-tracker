/// 食品分類列舉
/// 
/// 定義食品的分類類型，每個分類有對應的建議保存天數：
/// - [meat]: 肉類（建議 3 天）
/// - [vegetable]: 蔬果（建議 7 天）
/// - [dairy]: 乳製品（建議 7 天）
/// - [frozen]: 冷凍食品（建議 30 天）
/// - [seasoning]: 調味料（建議 90 天）
/// - [other]: 其他（建議 7 天）
enum FoodCategory {
  /// 肉類（建議保存 3 天）
  meat,

  /// 蔬果（建議保存 7 天）
  vegetable,

  /// 乳製品（建議保存 7 天）
  dairy,

  /// 冷凍食品（建議保存 30 天）
  frozen,

  /// 調味料（建議保存 90 天）
  seasoning,

  /// 其他（建議保存 7 天）
  other,
}

/// FoodCategory 擴展方法
extension FoodCategoryExtension on FoodCategory {
  /// 取得分類的中文名稱
  String get displayName {
    switch (this) {
      case FoodCategory.meat:
        return '肉類';
      case FoodCategory.vegetable:
        return '蔬果';
      case FoodCategory.dairy:
        return '乳製品';
      case FoodCategory.frozen:
        return '冷凍食品';
      case FoodCategory.seasoning:
        return '調味料';
      case FoodCategory.other:
        return '其他';
    }
  }

  /// 取得分類的建議保存天數
  int get suggestedDays {
    switch (this) {
      case FoodCategory.meat:
        return 3;
      case FoodCategory.vegetable:
        return 7;
      case FoodCategory.dairy:
        return 7;
      case FoodCategory.frozen:
        return 30;
      case FoodCategory.seasoning:
        return 90;
      case FoodCategory.other:
        return 7;
    }
  }
}
