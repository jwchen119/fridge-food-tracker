import 'dart:async';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

import '../../domain/entities/food_item.dart';
import '../../domain/entities/food_status.dart';
import '../../domain/services/notification_service.dart';
import '../datasources/database_helper.dart';
import '../repositories/food_repository_impl.dart';

/// 偵錯用：輸出通知排程相關訊息（正式版可設為空函數）
void _debugLog(String message) {
  // debugPrint('[NotificationService] $message');
}

/// Alarm ID for daily expiry check
const int kAlarmId = 0;

/// Unique task name for the daily expiry check background task.
const String kExpiryCheckTaskName = 'com.fridgefoodtracker.expiryCheck';

/// Notification channel ID for food expiry notifications.
const String kNotificationChannelId = 'food_expiry_channel';

/// Notification channel name displayed to users.
const String kNotificationChannelName = '食品過期提醒';

/// Notification channel description displayed to users.
const String kNotificationChannelDescription = '提醒您食品即將過期或已過期';

/// Action ID for the "Remove this food" button in expired notifications.
const String kRemoveFoodActionId = 'remove_food';

/// Payload prefix for notification payloads to identify food item IDs.
const String kPayloadPrefix = 'food_id:';

/// Group key for warning notifications (Android notification grouping).
const String kWarningGroupKey = 'com.fridgefoodtracker.WARNING_GROUP';

/// Group key for expired notifications (Android notification grouping).
const String kExpiredGroupKey = 'com.fridgefoodtracker.EXPIRED_GROUP';

/// Summary notification ID for warning group.
const int kWarningSummaryId = 999998;

/// Summary notification ID for expired group.
const int kExpiredSummaryId = 999999;

/// Scheduled daily check notification ID.
const int kScheduledCheckId = 999997;

// ===== 通知時間設定 =====
// 修改這兩個數字來調整每日通知檢查時間
const int kNotificationHour = 9;    // 小時 (0-23)
const int kNotificationMinute = 10;  // 分鐘 (0-59)
// ===== 通知時間設定結束 =====

// ===== 測試模式 =====
// 設為 true 時，通知會在 30 秒後觸發（忽略上面的時間設定）
const bool kTestMode = false;
// ===== 測試模式結束 =====

/// Implementation of [NotificationService] using flutter_local_notifications
/// with zonedSchedule for reliable scheduled notifications.
///
/// This implementation provides:
/// - Local notification display for warning and expired food items
/// - Daily scheduled notification check using AlarmManager (more reliable than WorkManager)
/// - Notification actions for quick food removal
/// - Deep linking to food detail pages when notifications are tapped
///
/// Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7
class NotificationServiceImpl implements NotificationService {
  /// The flutter_local_notifications plugin instance.
  final FlutterLocalNotificationsPlugin _notificationsPlugin;

  /// Callback function invoked when a notification is tapped.
  /// The payload contains the food item ID.
  final void Function(String? payload)? onNotificationTapped;

  /// Callback function invoked when the "Remove this food" action is tapped.
  /// The payload contains the food item ID.
  final void Function(String? payload)? onRemoveFoodAction;

  /// Creates a new [NotificationServiceImpl] instance.
  ///
  /// [notificationsPlugin] - Optional custom plugin instance for testing.
  /// [onNotificationTapped] - Callback when notification body is tapped.
  /// [onRemoveFoodAction] - Callback when "Remove" action button is tapped.
  NotificationServiceImpl({
    FlutterLocalNotificationsPlugin? notificationsPlugin,
    this.onNotificationTapped,
    this.onRemoveFoodAction,
  }) : _notificationsPlugin =
            notificationsPlugin ?? FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize() async {
    // Initialize timezone data
    tz_data.initializeTimeZones();
    
    // 設定本地時區
    final String timeZoneName = DateTime.now().timeZoneName;
    _debugLog('系統時區名稱: $timeZoneName');
    _debugLog('系統時區偏移: ${DateTime.now().timeZoneOffset}');
    
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Taipei'));
      _debugLog('已設定時區為: Asia/Taipei');
    } catch (e) {
      _debugLog('設定時區失敗: $e，使用 UTC');
    }
    
    // Initialize Android Alarm Manager
    await AndroidAlarmManager.initialize();
    _debugLog('Android Alarm Manager 初始化完成');
    
    // Android initialization settings
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // Combined initialization settings
    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    // Initialize the plugin with notification tap callback
    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    // Create the notification channel for Android
    await _createNotificationChannel();

    // Request notification permissions on Android 13+
    await _requestPermissions();
    
    _debugLog('通知服務初始化完成');
  }

  /// Creates the Android notification channel for food expiry notifications.
  Future<void> _createNotificationChannel() async {
    const androidChannel = AndroidNotificationChannel(
      kNotificationChannelId,
      kNotificationChannelName,
      description: kNotificationChannelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  /// Requests notification permissions on Android 13+.
  Future<void> _requestPermissions() async {
    if (Platform.isAndroid) {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        final notificationGranted = await androidPlugin.requestNotificationsPermission();
        _debugLog('通知權限: $notificationGranted');
        
        final exactAlarmGranted = await androidPlugin.requestExactAlarmsPermission();
        _debugLog('精確鬧鐘權限: $exactAlarmGranted');
        
        // 檢查是否可以排程精確鬧鐘
        final canScheduleExact = await androidPlugin.canScheduleExactNotifications();
        _debugLog('可以排程精確通知: $canScheduleExact');
        
        if (canScheduleExact != true) {
          _debugLog('⚠️ 警告：無法排程精確通知！請到設定中允許此應用程式使用精確鬧鐘');
        }
      }
    }
  }

  /// Handles notification response when user interacts with a notification.
  void _onNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    
    // Handle daily check notification - perform the actual check
    if (payload == 'daily_check') {
      performExpiryCheckNow();
      return;
    }
    
    if (response.actionId == kRemoveFoodActionId) {
      // User tapped "Remove this food" action button
      onRemoveFoodAction?.call(payload);
    } else {
      // User tapped the notification body
      onNotificationTapped?.call(payload);
    }
  }

  @override
  Future<void> scheduleExpiryCheck() async {
    _debugLog('===== 開始排程每日通知檢查 =====');
    _debugLog('測試模式: $kTestMode');
    _debugLog('設定時間: $kNotificationHour:${kNotificationMinute.toString().padLeft(2, '0')}');
    
    // 取消現有的 Alarm
    await AndroidAlarmManager.cancel(kAlarmId);
    _debugLog('已取消現有排程');

    // 計算下一個通知時間
    final now = DateTime.now();
    _debugLog('目前時間: $now');
    
    DateTime scheduledTime;
    
    if (kTestMode) {
      // 測試模式：30 秒後觸發
      scheduledTime = now.add(const Duration(seconds: 30));
      _debugLog('測試模式：排程 30 秒後 ($scheduledTime)');
    } else {
      scheduledTime = DateTime(
        now.year,
        now.month,
        now.day,
        kNotificationHour,
        kNotificationMinute,
      );
      
      // 如果目標時間已過，排程到明天
      if (now.isAfter(scheduledTime)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }
      _debugLog('排程時間: $scheduledTime');
    }
    
    // 使用 AndroidAlarmManager 排程背景任務
    final success = await AndroidAlarmManager.oneShotAt(
      scheduledTime,
      kAlarmId,
      alarmCallback,
      exact: true,
      wakeup: true,
      rescheduleOnReboot: true,
      allowWhileIdle: true,
    );
    
    if (success) {
      _debugLog('✅ AndroidAlarmManager 排程成功！');
      _debugLog('預計觸發時間: $scheduledTime');
    } else {
      _debugLog('❌ AndroidAlarmManager 排程失敗');
    }
    
    _debugLog('===== 排程完成 =====');
  }

  @override
  Future<void> scheduleExpiryCheckWithSettings(int hour, int minute, bool enabled) async {
    _debugLog('===== 使用設定排程通知 =====');
    _debugLog('啟用: $enabled, 時間: $hour:${minute.toString().padLeft(2, '0')}');
    
    // 取消現有的 Alarm
    await AndroidAlarmManager.cancel(kAlarmId);
    
    // 如果通知被停用，直接返回
    if (!enabled) {
      _debugLog('通知已停用，不排程');
      return;
    }

    // 計算下一個通知時間
    final now = DateTime.now();
    var scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    
    // 如果目標時間已過，排程到明天
    if (now.isAfter(scheduledTime)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }
    
    // 使用 AndroidAlarmManager 排程背景任務
    final success = await AndroidAlarmManager.oneShotAt(
      scheduledTime,
      kAlarmId,
      alarmCallback,
      exact: true,
      wakeup: true,
      rescheduleOnReboot: true,
      allowWhileIdle: true,
    );
    
    _debugLog(success ? '✅ 排程成功: $scheduledTime' : '❌ 排程失敗');
  }
  
  /// 立即執行過期檢查（不影響排程）
  Future<void> _performImmediateCheck() async {
    _debugLog('執行立即檢查...');
    
    // Get all food items from the database
    final databaseHelper = DatabaseHelper();
    final repository = FoodRepositoryImpl(databaseHelper: databaseHelper);
    final foods = await repository.getAllFoods();
    
    int warningCount = 0;
    int expiredCount = 0;
    
    // Check each food item and send appropriate notifications
    for (final food in foods) {
      if (food.id == null) continue;
      
      final status = food.status;
      
      if (status == FoodStatus.expired) {
        await showExpiredNotification(food);
        expiredCount++;
      } else if (status == FoodStatus.warning) {
        await showWarningNotification(food);
        warningCount++;
      }
    }
    
    _debugLog('立即檢查完成: $warningCount 個警告, $expiredCount 個過期');
  }
  
  /// 立即執行過期檢查並發送通知
  /// 可供外部調用進行手動測試
  Future<void> performExpiryCheckNow() async {
    _debugLog('performExpiryCheckNow 被調用');
    
    // Get all food items from the database
    final databaseHelper = DatabaseHelper();
    final repository = FoodRepositoryImpl(databaseHelper: databaseHelper);
    final foods = await repository.getAllFoods();
    
    int warningCount = 0;
    int expiredCount = 0;
    
    // Check each food item and send appropriate notifications
    for (final food in foods) {
      if (food.id == null) continue;
      
      final status = food.status;
      
      if (status == FoodStatus.expired) {
        await showExpiredNotification(food);
        expiredCount++;
      } else if (status == FoodStatus.warning) {
        await showWarningNotification(food);
        warningCount++;
      }
    }
    
    _debugLog('檢查完成: $warningCount 個警告, $expiredCount 個過期');
    
    // 重新排程下一次檢查
    await _scheduleNextDayCheck();
  }
  
  /// 排程明天的檢查
  Future<void> _scheduleNextDayCheck() async {
    _debugLog('排程下一次檢查...');
    
    final now = DateTime.now();
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
      kNotificationHour,
      kNotificationMinute,
    );
    
    _debugLog('下次排程時間: $tomorrow');
    
    await AndroidAlarmManager.cancel(kAlarmId);
    final success = await AndroidAlarmManager.oneShotAt(
      tomorrow,
      kAlarmId,
      alarmCallback,
      exact: true,
      wakeup: true,
      rescheduleOnReboot: true,
      allowWhileIdle: true,
    );
    
    if (success) {
      _debugLog('✅ 下次檢查排程成功');
    } else {
      _debugLog('❌ 下次檢查排程失敗');
    }
  }

  @override
  Future<void> showWarningNotification(FoodItem food) async {
    if (food.id == null) return;

    final daysRemaining = food.daysUntilExpiry;
    final daysText = daysRemaining == 1 ? '1 天' : '$daysRemaining 天';

    final androidDetails = AndroidNotificationDetails(
      kNotificationChannelId,
      kNotificationChannelName,
      channelDescription: kNotificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFFFA000), // Warning yellow/orange color
      groupKey: kWarningGroupKey, // Group notifications together
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    // Validates: Requirements 3.1 - Send warning notification when food is about to expire
    await _notificationsPlugin.show(
      _getWarningNotificationId(food.id!),
      '⚠️ 食品即將過期',
      '${food.name} 將在 $daysText 後過期',
      notificationDetails,
      payload: '$kPayloadPrefix${food.id}',
    );

    // Show summary notification for the group
    await _showWarningSummaryNotification();
  }

  /// Shows a summary notification for the warning group.
  Future<void> _showWarningSummaryNotification() async {
    final androidDetails = AndroidNotificationDetails(
      kNotificationChannelId,
      kNotificationChannelName,
      channelDescription: kNotificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFFFA000),
      groupKey: kWarningGroupKey,
      setAsGroupSummary: true, // This is the summary notification
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      kWarningSummaryId,
      '⚠️ 食品即將過期',
      '有多個食品即將過期',
      notificationDetails,
    );
  }

  @override
  Future<void> showExpiredNotification(FoodItem food) async {
    if (food.id == null) return;

    // Validates: Requirements 3.6 - Provide "Remove this food" action button
    final androidDetails = AndroidNotificationDetails(
      kNotificationChannelId,
      kNotificationChannelName,
      channelDescription: kNotificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFF44336), // Expired red color
      groupKey: kExpiredGroupKey, // Group notifications together
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          kRemoveFoodActionId,
          '移除此食品',
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    // Validates: Requirements 3.2, 3.3 - Send expired notification (daily for unremoved items)
    await _notificationsPlugin.show(
      _getExpiredNotificationId(food.id!),
      '🚨 食品已過期',
      '${food.name} 已經過期，請盡快處理',
      notificationDetails,
      payload: '$kPayloadPrefix${food.id}',
    );

    // Show summary notification for the group
    await _showExpiredSummaryNotification();
  }

  /// Shows a summary notification for the expired group.
  Future<void> _showExpiredSummaryNotification() async {
    final androidDetails = AndroidNotificationDetails(
      kNotificationChannelId,
      kNotificationChannelName,
      channelDescription: kNotificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFF44336),
      groupKey: kExpiredGroupKey,
      setAsGroupSummary: true, // This is the summary notification
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      kExpiredSummaryId,
      '🚨 食品已過期',
      '有多個食品已過期',
      notificationDetails,
    );
  }

  @override
  Future<void> cancelNotification(int foodId) async {
    // Cancel both warning and expired notifications for this food item
    await _notificationsPlugin.cancel(_getWarningNotificationId(foodId));
    await _notificationsPlugin.cancel(_getExpiredNotificationId(foodId));
  }

  @override
  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  /// Generates a unique notification ID for warning notifications.
  /// Uses the food ID multiplied by 2 to avoid collision with expired notifications.
  int _getWarningNotificationId(int foodId) => foodId * 2;

  /// Generates a unique notification ID for expired notifications.
  /// Uses the food ID multiplied by 2 plus 1 to avoid collision with warning notifications.
  int _getExpiredNotificationId(int foodId) => foodId * 2 + 1;
}

/// Extracts the food ID from a notification payload.
///
/// Returns null if the payload is invalid or doesn't contain a valid food ID.
int? extractFoodIdFromPayload(String? payload) {
  if (payload == null) return null;
  
  if (payload.startsWith(kPayloadPrefix)) {
    final idString = payload.substring(kPayloadPrefix.length);
    return int.tryParse(idString);
  }
  
  // Fallback for legacy payloads that are just the ID
  return int.tryParse(payload);
}

/// Handles the "Remove this food" action from a notification.
///
/// This function deletes the food item from the database and cancels
/// any related notifications.
///
/// Validates: Requirements 3.7
Future<void> handleRemoveFoodAction(String? payload) async {
  final foodId = extractFoodIdFromPayload(payload);
  if (foodId == null) return;
  
  // Delete the food item from the database
  final databaseHelper = DatabaseHelper();
  final repository = FoodRepositoryImpl(databaseHelper: databaseHelper);
  await repository.deleteFood(foodId);
  
  // Cancel any related notifications
  final notificationsPlugin = FlutterLocalNotificationsPlugin();
  await notificationsPlugin.cancel(foodId * 2); // Warning notification
  await notificationsPlugin.cancel(foodId * 2 + 1); // Expired notification
}

/// Top-level callback function for AndroidAlarmManager.
/// This function is called when the scheduled alarm fires.
/// It must be a top-level function (not a class method).
@pragma('vm:entry-point')
Future<void> alarmCallback() async {
  debugPrint('[AlarmCallback] ⏰ 背景鬧鐘觸發！');
  
  // Initialize the notification plugin for background use
  final notificationsPlugin = FlutterLocalNotificationsPlugin();
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  
  await notificationsPlugin.initialize(initSettings);
  
  // Create notification channel
  const androidChannel = AndroidNotificationChannel(
    kNotificationChannelId,
    kNotificationChannelName,
    description: kNotificationChannelDescription,
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
  );
  
  await notificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(androidChannel);
  
  // Get all food items from the database
  final databaseHelper = DatabaseHelper();
  final repository = FoodRepositoryImpl(databaseHelper: databaseHelper);
  final foods = await repository.getAllFoods();
  
  debugPrint('[AlarmCallback] 檢查 ${foods.length} 個食品項目');
  
  int warningCount = 0;
  int expiredCount = 0;
  
  // Check each food item and send appropriate notifications
  for (final food in foods) {
    if (food.id == null) continue;
    
    final status = food.status;
    
    if (status == FoodStatus.expired) {
      await _showExpiredNotificationBackground(notificationsPlugin, food);
      expiredCount++;
    } else if (status == FoodStatus.warning) {
      await _showWarningNotificationBackground(notificationsPlugin, food);
      warningCount++;
    }
  }
  
  debugPrint('[AlarmCallback] 檢查完成: $warningCount 個警告, $expiredCount 個過期');
  
  // 如果沒有任何需要通知的項目，顯示一個測試通知
  if (warningCount == 0 && expiredCount == 0) {
    await notificationsPlugin.show(
      kScheduledCheckId,
      '🔔 食品過期檢查完成',
      '目前沒有即將過期或已過期的食品',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          kNotificationChannelId,
          kNotificationChannelName,
          channelDescription: kNotificationChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
        ),
      ),
    );
  }
  
  // 重新排程下一次檢查（非測試模式）
  if (!kTestMode) {
    await _scheduleNextAlarm();
  }
}

/// 在背景排程下一次鬧鐘
Future<void> _scheduleNextAlarm() async {
  final now = DateTime.now();
  final tomorrow = DateTime(
    now.year,
    now.month,
    now.day + 1,
    kNotificationHour,
    kNotificationMinute,
  );
  
  debugPrint('[AlarmCallback] 排程下次檢查: $tomorrow');
  
  await AndroidAlarmManager.oneShotAt(
    tomorrow,
    kAlarmId,
    alarmCallback,
    exact: true,
    wakeup: true,
    rescheduleOnReboot: true,
    allowWhileIdle: true,
  );
}

/// Shows a warning notification in background context.
Future<void> _showWarningNotificationBackground(
  FlutterLocalNotificationsPlugin plugin,
  FoodItem food,
) async {
  if (food.id == null) return;

  final daysRemaining = food.daysUntilExpiry;
  final daysText = daysRemaining == 1 ? '1 天' : '$daysRemaining 天';

  final androidDetails = AndroidNotificationDetails(
    kNotificationChannelId,
    kNotificationChannelName,
    channelDescription: kNotificationChannelDescription,
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
    color: const Color(0xFFFFA000),
    groupKey: kWarningGroupKey,
  );

  final notificationDetails = NotificationDetails(android: androidDetails);

  await plugin.show(
    food.id! * 2,
    '⚠️ 食品即將過期',
    '${food.name} 將在 $daysText 後過期',
    notificationDetails,
    payload: '$kPayloadPrefix${food.id}',
  );
}

/// Shows an expired notification in background context.
Future<void> _showExpiredNotificationBackground(
  FlutterLocalNotificationsPlugin plugin,
  FoodItem food,
) async {
  if (food.id == null) return;

  final androidDetails = AndroidNotificationDetails(
    kNotificationChannelId,
    kNotificationChannelName,
    channelDescription: kNotificationChannelDescription,
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
    color: const Color(0xFFF44336),
    groupKey: kExpiredGroupKey,
    actions: <AndroidNotificationAction>[
      const AndroidNotificationAction(
        kRemoveFoodActionId,
        '移除此食品',
        showsUserInterface: true,
        cancelNotification: true,
      ),
    ],
  );

  final notificationDetails = NotificationDetails(android: androidDetails);

  await plugin.show(
    food.id! * 2 + 1,
    '🚨 食品已過期',
    '${food.name} 已經過期，請盡快處理',
    notificationDetails,
    payload: '$kPayloadPrefix${food.id}',
  );
}
