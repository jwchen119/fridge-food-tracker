import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fridge_food_tracker/data/services/notification_handler.dart';
import 'package:fridge_food_tracker/data/services/notification_service_impl.dart';
import 'package:fridge_food_tracker/domain/entities/food_item.dart';
import 'package:fridge_food_tracker/domain/entities/food_category.dart';
import 'package:fridge_food_tracker/domain/repositories/food_repository.dart';
import 'package:fridge_food_tracker/domain/services/image_processor.dart';

/// Mock implementation of FoodRepository for testing.
class MockFoodRepository implements FoodRepository {
  final Map<int, FoodItem> _foods = {};
  int _nextId = 1;
  
  void addFood(FoodItem food) {
    final id = food.id ?? _nextId++;
    _foods[id] = food.copyWith(id: id);
  }
  
  @override
  Future<List<FoodItem>> getAllFoods() async {
    return _foods.values.toList();
  }
  
  @override
  Future<FoodItem?> getFoodById(int id) async {
    return _foods[id];
  }
  
  @override
  Future<int> insertFood(FoodItem food) async {
    final id = _nextId++;
    _foods[id] = food.copyWith(id: id);
    return id;
  }
  
  @override
  Future<void> updateFood(FoodItem food) async {
    if (food.id != null) {
      _foods[food.id!] = food;
    }
  }
  
  @override
  Future<void> deleteFood(int id) async {
    _foods.remove(id);
  }
  
  @override
  Future<void> deleteFoods(List<int> ids) async {
    for (final id in ids) {
      _foods.remove(id);
    }
  }
  
  @override
  Future<List<FoodItem>> getExpiredFoods() async {
    return _foods.values.where((f) => f.daysUntilExpiry < 0).toList();
  }
  
  @override
  Future<List<FoodItem>> getFoodsByCategory(FoodCategory category) async {
    return _foods.values.where((f) => f.category == category).toList();
  }
}

/// Mock implementation of ImageProcessor for testing.
class MockImageProcessor implements ImageProcessor {
  final List<String> deletedImages = [];
  
  @override
  Future<String> compressAndSaveImage(String sourcePath) async {
    return 'compressed_$sourcePath';
  }
  
  @override
  Future<void> deleteImage(String imagePath) async {
    deletedImages.add(imagePath);
  }
}

/// Mock implementation of NotificationServiceImpl for testing.
class MockNotificationServiceImpl extends NotificationServiceImpl {
  final List<int> cancelledNotifications = [];
  
  MockNotificationServiceImpl() : super();
  
  @override
  Future<void> cancelNotification(int foodId) async {
    cancelledNotifications.add(foodId);
  }
}

void main() {
  group('NotificationHandler', () {
    late MockFoodRepository mockRepository;
    late MockImageProcessor mockImageProcessor;
    late MockNotificationServiceImpl mockNotificationService;
    late GlobalKey<NavigatorState> navigatorKey;
    late NotificationHandler handler;
    
    setUp(() {
      mockRepository = MockFoodRepository();
      mockImageProcessor = MockImageProcessor();
      mockNotificationService = MockNotificationServiceImpl();
      navigatorKey = GlobalKey<NavigatorState>();
      
      handler = NotificationHandler(
        navigatorKey: navigatorKey,
        foodRepository: mockRepository,
        notificationService: mockNotificationService,
        imageProcessor: mockImageProcessor,
      );
    });
    
    group('extractFoodIdFromPayload', () {
      test('extracts food ID from valid payload with prefix', () {
        final result = extractFoodIdFromPayload('food_id:123');
        expect(result, equals(123));
      });
      
      test('extracts food ID from legacy payload (just ID)', () {
        final result = extractFoodIdFromPayload('456');
        expect(result, equals(456));
      });
      
      test('returns null for null payload', () {
        final result = extractFoodIdFromPayload(null);
        expect(result, isNull);
      });
      
      test('returns null for invalid payload', () {
        final result = extractFoodIdFromPayload('invalid');
        expect(result, isNull);
      });
      
      test('returns null for empty payload', () {
        final result = extractFoodIdFromPayload('');
        expect(result, isNull);
      });
    });
    
    group('handleRemoveFoodAction', () {
      test('deletes food and cancels notification when food exists', () async {
        // Arrange
        final food = FoodItem(
          id: 1,
          name: 'Test Food',
          imagePath: '/path/to/image.jpg',
          expiryDate: DateTime.now().add(const Duration(days: 5)),
          category: FoodCategory.other,
          createdAt: DateTime.now(),
        );
        mockRepository.addFood(food);
        
        // Act
        await handler.handleRemoveFoodAction('food_id:1');
        
        // Assert
        expect(await mockRepository.getFoodById(1), isNull);
        expect(mockImageProcessor.deletedImages, contains('/path/to/image.jpg'));
        expect(mockNotificationService.cancelledNotifications, contains(1));
      });
      
      test('cancels notification even when food does not exist', () async {
        // Act
        await handler.handleRemoveFoodAction('food_id:999');
        
        // Assert
        expect(mockNotificationService.cancelledNotifications, contains(999));
      });
      
      test('handles food without image path', () async {
        // Arrange
        final food = FoodItem(
          id: 2,
          name: 'Test Food No Image',
          imagePath: null,
          expiryDate: DateTime.now().add(const Duration(days: 5)),
          category: FoodCategory.other,
          createdAt: DateTime.now(),
        );
        mockRepository.addFood(food);
        
        // Act
        await handler.handleRemoveFoodAction('food_id:2');
        
        // Assert
        expect(await mockRepository.getFoodById(2), isNull);
        expect(mockImageProcessor.deletedImages, isEmpty);
        expect(mockNotificationService.cancelledNotifications, contains(2));
      });
      
      test('handles null payload gracefully', () async {
        // Act & Assert - should not throw
        await handler.handleRemoveFoodAction(null);
        
        expect(mockNotificationService.cancelledNotifications, isEmpty);
      });
      
      test('handles invalid payload gracefully', () async {
        // Act & Assert - should not throw
        await handler.handleRemoveFoodAction('invalid');
        
        expect(mockNotificationService.cancelledNotifications, isEmpty);
      });
      
      test('calls onFoodDeleted callback after deletion', () async {
        // Arrange
        bool callbackCalled = false;
        final handlerWithCallback = NotificationHandler(
          navigatorKey: navigatorKey,
          foodRepository: mockRepository,
          notificationService: mockNotificationService,
          imageProcessor: mockImageProcessor,
          onFoodDeleted: () {
            callbackCalled = true;
          },
        );
        
        final food = FoodItem(
          id: 3,
          name: 'Test Food',
          expiryDate: DateTime.now().add(const Duration(days: 5)),
          category: FoodCategory.other,
          createdAt: DateTime.now(),
        );
        mockRepository.addFood(food);
        
        // Act
        await handlerWithCallback.handleRemoveFoodAction('food_id:3');
        
        // Assert
        expect(callbackCalled, isTrue);
      });
    });
    
    group('handleNotificationTap', () {
      test('cancels notification when food does not exist', () async {
        // Act
        await handler.handleNotificationTap('food_id:999');
        
        // Assert
        expect(mockNotificationService.cancelledNotifications, contains(999));
      });
      
      test('handles null payload gracefully', () async {
        // Act & Assert - should not throw
        await handler.handleNotificationTap(null);
        
        expect(mockNotificationService.cancelledNotifications, isEmpty);
      });
      
      test('handles invalid payload gracefully', () async {
        // Act & Assert - should not throw
        await handler.handleNotificationTap('invalid');
        
        expect(mockNotificationService.cancelledNotifications, isEmpty);
      });
    });
  });
  
  group('Payload constants', () {
    test('kPayloadPrefix is correct', () {
      expect(kPayloadPrefix, equals('food_id:'));
    });
    
    test('kRemoveFoodActionId is correct', () {
      expect(kRemoveFoodActionId, equals('remove_food'));
    });
  });
}
