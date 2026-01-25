/// 食品名稱預設詞條實體
/// 
/// 每個分類下可以有多個預設的食品名稱，
/// 方便用戶快速選擇常用的食品名稱。
class FoodNamePreset {
  /// 詞條 ID（資料庫自動生成）
  final int? id;

  /// 所屬分類 ID
  final int categoryId;

  /// 食品名稱
  final String name;

  /// 建立時間
  final DateTime createdAt;

  const FoodNamePreset({
    this.id,
    required this.categoryId,
    required this.name,
    required this.createdAt,
  });

  /// 從 Map 建立實體（資料庫讀取用）
  factory FoodNamePreset.fromMap(Map<String, dynamic> map) {
    return FoodNamePreset(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int,
      name: map['name'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// 轉換為 Map（資料庫寫入用）
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'name': name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// 複製並修改
  FoodNamePreset copyWith({
    int? id,
    int? categoryId,
    String? name,
    DateTime? createdAt,
  }) {
    return FoodNamePreset(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FoodNamePreset &&
        other.id == id &&
        other.categoryId == categoryId &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, categoryId, name);

  @override
  String toString() {
    return 'FoodNamePreset(id: $id, categoryId: $categoryId, name: $name)';
  }
}
