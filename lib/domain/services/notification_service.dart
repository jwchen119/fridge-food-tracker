import '../entities/food_item.dart';

/// Abstract interface for notification operations.
///
/// This interface defines the contract for managing local notifications
/// related to food expiry reminders. It handles scheduling daily checks,
/// showing warning and expired notifications, and managing notification
/// lifecycle.
///
/// Validates: Requirements 3.5
abstract class NotificationService {
  /// Initializes the notification service.
  ///
  /// This method must be called before any other notification operations.
  /// It sets up the notification channels, requests necessary permissions,
  /// and configures the notification plugin.
  ///
  /// Returns a [Future] that completes when initialization is done.
  Future<void> initialize();

  /// Schedules a daily expiry check at the configured time.
  ///
  /// This method sets up a scheduled notification using AlarmManager to check
  /// all food items daily and send appropriate notifications for items
  /// that are expiring soon or have already expired.
  ///
  /// Validates: Requirements 3.5
  Future<void> scheduleExpiryCheck();

  /// Schedules a daily expiry check with custom settings.
  ///
  /// [hour] - The hour to trigger the notification (0-23).
  /// [minute] - The minute to trigger the notification (0-59).
  /// [enabled] - Whether notifications are enabled.
  Future<void> scheduleExpiryCheckWithSettings(int hour, int minute, bool enabled);

  /// Shows a warning notification for a food item that is about to expire.
  ///
  /// The notification displays the food name and the number of days
  /// remaining until expiry. Tapping the notification opens the app
  /// and navigates to the food item's detail page.
  ///
  /// [food] - The food item that is about to expire.
  ///
  /// Validates: Requirements 3.1
  Future<void> showWarningNotification(FoodItem food);

  /// Shows an expired notification for a food item that has passed its expiry date.
  ///
  /// The notification displays the food name and includes a "Remove this food"
  /// action button. Tapping the notification opens the app and navigates to
  /// the food item's detail page.
  ///
  /// [food] - The food item that has expired.
  ///
  /// Validates: Requirements 3.2, 3.6
  Future<void> showExpiredNotification(FoodItem food);

  /// Cancels a notification for a specific food item.
  ///
  /// [foodId] - The ID of the food item whose notification should be cancelled.
  Future<void> cancelNotification(int foodId);

  /// Cancels all pending notifications.
  ///
  /// This is useful when the user wants to clear all notifications or
  /// when the app needs to reset its notification state.
  Future<void> cancelAllNotifications();
}
