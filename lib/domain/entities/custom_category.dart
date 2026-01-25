/// 自訂分類實體
/// 
/// 用戶可以新增自訂的食品分類，每個分類有：
/// - 名稱
/// - 建議保存天數
/// - 預設的食品名稱詞條列表
class CustomCategory {
  /// 分類 ID（資料庫自動生成）
  final int? id;

  /// 分類名稱
  final String name;

  /// 建議保存天數
  final int suggestedDays;

  /// 建立時間
  final DateTime createdAt;

  /// 是否為系統預設分類（不可刪除）
  final bool isSystem;

  const CustomCategory({
    this.id,
    required this.name,
    required this.suggestedDays,
    required this.createdAt,
    this.isSystem = false,
  });

  /// 從 Map 建立實體（資料庫讀取用）
  factory CustomCategory.fromMap(Map<String, dynamic> map) {
    return CustomCategory(
      id: map['id'] as int?,
      name: map['name'] as String,
      suggestedDays: map['suggested_days'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      isSystem: (map['is_system'] as int) == 1,
    );
  }

  /// 轉換為 Map（資料庫寫入用）
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'suggested_days': suggestedDays,
      'created_at': createdAt.toIso8601String(),
      'is_system': isSystem ? 1 : 0,
    };
  }

  /// 複製並修改
  CustomCategory copyWith({
    int? id,
    String? name,
    int? suggestedDays,
    DateTime? createdAt,
    bool? isSystem,
  }) {
    return CustomCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      suggestedDays: suggestedDays ?? this.suggestedDays,
      createdAt: createdAt ?? this.createdAt,
      isSystem: isSystem ?? this.isSystem,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomCategory &&
        other.id == id &&
        other.name == name &&
        other.suggestedDays == suggestedDays;
  }

  @override
  int get hashCode => Object.hash(id, name, suggestedDays);

  @override
  String toString() {
    return 'CustomCategory(id: $id, name: $name, suggestedDays: $suggestedDays)';
  }
}
