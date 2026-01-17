import 'package:flutter/material.dart';

import '../../data/services/settings_service.dart';

/// 設定狀態管理 Provider
class SettingsProvider extends ChangeNotifier {
  final SettingsService _settingsService;

  SettingsProvider({required SettingsService settingsService})
      : _settingsService = settingsService;

  // ===== 通知設定 =====

  bool get notificationEnabled => _settingsService.notificationEnabled;

  Future<void> setNotificationEnabled(bool value) async {
    await _settingsService.setNotificationEnabled(value);
    notifyListeners();
  }

  TimeOfDay get notificationTime => _settingsService.notificationTime;

  Future<void> setNotificationTime(TimeOfDay time) async {
    await _settingsService.setNotificationTime(time);
    notifyListeners();
  }

  // ===== 預設值設定 =====

  int get defaultWarningDays => _settingsService.defaultWarningDays;

  Future<void> setDefaultWarningDays(int days) async {
    await _settingsService.setDefaultWarningDays(days);
    notifyListeners();
  }

  // ===== 顯示設定 =====

  SortBy get sortBy => _settingsService.sortBy;

  Future<void> setSortBy(SortBy value) async {
    await _settingsService.setSortBy(value);
    notifyListeners();
  }

  SortOrder get sortOrder => _settingsService.sortOrder;

  Future<void> setSortOrder(SortOrder value) async {
    await _settingsService.setSortOrder(value);
    notifyListeners();
  }

  // ===== 主題設定 =====

  AppThemeMode get themeMode => _settingsService.themeMode;

  Future<void> setThemeMode(AppThemeMode value) async {
    await _settingsService.setThemeMode(value);
    notifyListeners();
  }
}
