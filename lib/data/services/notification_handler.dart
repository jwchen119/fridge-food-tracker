import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/entities/food_item.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/services/image_processor.dart';
import '../../presentation/screens/food_detail_screen.dart';
import 'notification_service_impl.dart';

/// Handles notification interactions and deep linking.
///
/// This class manages:
/// - Navigation to food detail screen when notification is tapped
/// - Handling "Remove this food" action from notifications
/// - Canceling notifications after food is deleted
///
/// Validates: Requirements 3.4, 3.7
class NotificationHandler {
  /// The global navigator key used for navigation from notification callbacks.
  final GlobalKey<NavigatorState> navigatorKey;

  /// The food repository for fetching and deleting food items.
  final FoodRepository foodRepository;

  /// The image processor for deleting food images.
  final ImageProcessor? imageProcessor;

  /// The notification service for canceling notifications.
  final NotificationServiceImpl notificationService;

  /// Callback to refresh the food list after deletion.
  final VoidCallback? onFoodDeleted;

  /// Creates a new [NotificationHandler] instance.
  NotificationHandler({
    required this.navigatorKey,
    required this.foodRepository,
    required this.notificationService,
    this.imageProcessor,
    this.onFoodDeleted,
  });

  /// Handles notification tap by navigating to the food detail screen.
  ///
  /// Parses the payload to extract the food ID, fetches the food item
  /// from the repository, and navigates to the detail screen.
  ///
  /// Validates: Requirements 3.4
  Future<void> handleNotificationTap(String? payload) async {
    final foodId = extractFoodIdFromPayload(payload);
    if (foodId == null) return;

    // Fetch the food item from the repository
    final food = await foodRepository.getFoodById(foodId);
    if (food == null) {
      // Food item no longer exists, cancel any related notifications
      await notificationService.cancelNotification(foodId);
      return;
    }

    // Navigate to the food detail screen
    _navigateToFoodDetail(food);
  }

  /// Handles the "Remove this food" action from a notification.
  ///
  /// Deletes the food item from the database, removes the associated image,
  /// and cancels any related notifications.
  ///
  /// Validates: Requirements 3.7
  Future<void> handleRemoveFoodAction(String? payload) async {
    final foodId = extractFoodIdFromPayload(payload);
    if (foodId == null) return;

    // Fetch the food item to get the image path
    final food = await foodRepository.getFoodById(foodId);
    
    if (food != null) {
      // Delete the associated image if it exists
      if (food.imagePath != null && 
          food.imagePath!.isNotEmpty && 
          imageProcessor != null) {
        try {
          await imageProcessor!.deleteImage(food.imagePath!);
        } catch (e) {
          // Log error but continue with deletion
          debugPrint('Failed to delete image: $e');
        }
      }

      // Delete the food item from the database
      await foodRepository.deleteFood(foodId);
    }

    // Cancel any related notifications
    await notificationService.cancelNotification(foodId);

    // Notify listeners that a food item was deleted
    onFoodDeleted?.call();
  }

  /// Navigates to the food detail screen.
  void _navigateToFoodDetail(FoodItem food) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    navigator.push(
      MaterialPageRoute(
        builder: (context) => FoodDetailScreen(
          food: food,
          foodRepository: foodRepository,
          imageProcessor: imageProcessor,
        ),
      ),
    );
  }

  /// Checks for any notification that launched the app and handles it.
  ///
  /// This should be called during app initialization to handle the case
  /// where the app was launched by tapping a notification.
  Future<void> checkInitialNotification() async {
    final plugin = FlutterLocalNotificationsPlugin();
    final details = await plugin.getNotificationAppLaunchDetails();
    
    if (details != null && 
        details.didNotificationLaunchApp && 
        details.notificationResponse != null) {
      final response = details.notificationResponse!;
      
      if (response.actionId == kRemoveFoodActionId) {
        // User tapped "Remove this food" action
        await handleRemoveFoodAction(response.payload);
      } else {
        // User tapped the notification body
        await handleNotificationTap(response.payload);
      }
    }
  }
}
