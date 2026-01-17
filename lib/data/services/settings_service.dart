import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 排序方式枚舉
enum SortBy {
  expiryDate,
  name,
  category,
  createdAt,
}

/// 排序順序枚舉
enum SortOrder {
  ascending,
  descending,
}

/// 主題模式枚舉
enum AppThemeMode {
  /// 淺色模式
  light,
  /// 深色模式
  dark,
  /// 跟隨系統
  system,
}

/// 設定服務 - 管理 APP 設定的持久化存儲
class SettingsService {
  static const String _keyNotificationEnabled = 'notification_enabled';
  static const String _keyNotificationHour = 'notification_hour';
  static const String _keyNotificationMinute = 'notification_minute';
  static const String _keyDefaultWarningDays = 'default_warning_days';
  static const String _keySortBy = 'sort_by';
  static const String _keySortOrder = 'sort_order';
  static const String _keyThemeMode = 'theme_mode';

  SharedPreferences? _prefs;

  /// 初始化設定服務
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// 確保已初始化
  SharedPreferences get _preferences {
    if (_prefs == null) {
      throw StateError('SettingsService 尚未初始化，請先呼叫 initialize()');
    }
    return _prefs!;
  }

  // ===== 通知設定 =====

  /// 取得通知是否啟用
  bool get notificationEnabled => _preferences.getBool(_keyNotificationEnabled) ?? true;

  /// 設定通知是否啟用
  Future<void> setNotificationEnabled(bool value) async {
    await _preferences.setBool(_keyNotificationEnabled, value);
  }

  /// 取得通知時間
  TimeOfDay get notificationTime {
    final hour = _preferences.getInt(_keyNotificationHour) ?? 9;
    final minute = _preferences.getInt(_keyNotificationMinute) ?? 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  /// 設定通知時間
  Future<void> setNotificationTime(TimeOfDay time) async {
    await _preferences.setInt(_keyNotificationHour, time.hour);
    await _preferences.setInt(_keyNotificationMinute, time.minute);
  }

  // ===== 預設值設定 =====

  /// 取得預設預警天數
  int get defaultWarningDays => _preferences.getInt(_keyDefaultWarningDays) ?? 3;

  /// 設定預設預警天數
  Future<void> setDefaultWarningDays(int days) async {
    await _preferences.setInt(_keyDefaultWarningDays, days);
  }

  // ===== 顯示設定 =====

  /// 取得排序方式
  SortBy get sortBy {
    final index = _preferences.getInt(_keySortBy) ?? 0;
    return SortBy.values[index.clamp(0, SortBy.values.length - 1)];
  }

  /// 設定排序方式
  Future<void> setSortBy(SortBy value) async {
    await _preferences.setInt(_keySortBy, value.index);
  }

  /// 取得排序順序
  SortOrder get sortOrder {
    final index = _preferences.getInt(_keySortOrder) ?? 0;
    return SortOrder.values[index.clamp(0, SortOrder.values.length - 1)];
  }

  /// 設定排序順序
  Future<void> setSortOrder(SortOrder value) async {
    await _preferences.setInt(_keySortOrder, value.index);
  }

  // ===== 主題設定 =====

  /// 取得主題模式
  AppThemeMode get themeMode {
    final index = _preferences.getInt(_keyThemeMode) ?? 2; // 預設跟隨系統
    return AppThemeMode.values[index.clamp(0, AppThemeMode.values.length - 1)];
  }

  /// 設定主題模式
  Future<void> setThemeMode(AppThemeMode value) async {
    await _preferences.setInt(_keyThemeMode, value.index);
  }

  // ===== 資料管理 =====

  /// 清除所有設定（重置為預設值）
  Future<void> clearAllSettings() async {
    await _preferences.clear();
  }
}

/// 排序方式的顯示名稱
extension SortByExtension on SortBy {
  String get displayName {
    switch (this) {
      case SortBy.expiryDate:
        return '過期日期';
      case SortBy.name:
        return '名稱';
      case SortBy.category:
        return '分類';
      case SortBy.createdAt:
        return '新增時間';
    }
  }
}

/// 排序順序的顯示名稱
extension SortOrderExtension on SortOrder {
  String get displayName {
    switch (this) {
      case SortOrder.ascending:
        return '升序';
      case SortOrder.descending:
        return '降序';
    }
  }
}

/// 主題模式的顯示名稱
extension AppThemeModeExtension on AppThemeMode {
  String get displayName {
    switch (this) {
      case AppThemeMode.light:
        return '淺色';
      case AppThemeMode.dark:
        return '深色';
      case AppThemeMode.system:
        return '跟隨系統';
    }
  }

  /// 轉換為 Flutter 的 ThemeMode
  ThemeMode get toThemeMode {
    switch (this) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }
}
