import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fridge_food_tracker/domain/entities/food_item.dart';
import 'package:fridge_food_tracker/domain/entities/food_category.dart';
import 'package:fridge_food_tracker/domain/repositories/food_repository.dart';
import 'package:fridge_food_tracker/presentation/screens/edit_food_screen.dart';

/// Mock FoodRepository for testing
class MockFoodRepository implements FoodRepository {
  FoodItem? lastUpdatedFood;
  bool shouldThrowError = false;

  @override
  Future<void> updateFood(FoodItem food) async {
    if (shouldThrowError) {
      throw Exception('Test error');
    }
    lastUpdatedFood = food;
  }

  @override
  Future<List<FoodItem>> getAllFoods() async => [];

  @override
  Future<FoodItem?> getFoodById(int id) async => null;

  @override
  Future<int> insertFood(FoodItem food) async => 1;

  @override
  Future<void> deleteFood(int id) async {}

  @override
  Future<void> deleteFoods(List<int> ids) async {}

  @override
  Future<List<FoodItem>> getExpiredFoods() async => [];

  @override
  Future<List<FoodItem>> getFoodsByCategory(FoodCategory category) async => [];
}

void main() {
  late MockFoodRepository mockRepository;
  late FoodItem testFood;

  setUp(() {
    mockRepository = MockFoodRepository();
    testFood = FoodItem(
      id: 1,
      name: '測試食品',
      expiryDate: DateTime.now().add(const Duration(days: 7)),
      warningDays: 3,
      category: FoodCategory.other,
      createdAt: DateTime.now(),
    );
  });

  group('EditFoodScreen', () {
    testWidgets('displays initial food data correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Verify food name is displayed
      expect(find.text('測試食品'), findsOneWidget);
      
      // Verify the screen title
      expect(find.text('編輯食品'), findsOneWidget);
      
      // Verify section labels
      expect(find.text('食品名稱'), findsOneWidget);
      expect(find.text('食品分類'), findsOneWidget);
      expect(find.text('保存期限'), findsOneWidget);
      expect(find.text('預警天數'), findsOneWidget);
    });

    testWidgets('shows save button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Verify save button exists
      expect(find.text('儲存變更'), findsOneWidget);
    });

    testWidgets('allows editing food name', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Find the text field and clear it
      final textField = find.byType(TextField).first;
      await tester.enterText(textField, '新食品名稱');
      await tester.pump();

      // Verify the new text is entered
      expect(find.text('新食品名稱'), findsOneWidget);
    });

    testWidgets('shows warning days quick select buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Verify quick select buttons exist
      expect(find.text('1天'), findsOneWidget);
      expect(find.text('3天'), findsOneWidget);
      expect(find.text('7天'), findsOneWidget);
    });

    testWidgets('saves food when save button is pressed', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Tap the save button
      await tester.tap(find.text('儲存變更'));
      await tester.pumpAndSettle();

      // Verify the food was updated
      expect(mockRepository.lastUpdatedFood, isNotNull);
      expect(mockRepository.lastUpdatedFood!.name, '測試食品');
    });

    testWidgets('shows error message when save fails', (tester) async {
      mockRepository.shouldThrowError = true;

      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Tap the save button
      await tester.tap(find.text('儲存變更'));
      await tester.pumpAndSettle();

      // Verify error message is shown
      expect(find.textContaining('儲存失敗'), findsOneWidget);
    });

    testWidgets('disables save button when name is empty', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditFoodScreen(
            food: testFood,
            foodRepository: mockRepository,
          ),
        ),
      );

      // Clear the food name
      final textField = find.byType(TextField).first;
      await tester.enterText(textField, '');
      await tester.pump();

      // Find the save button and verify it's disabled
      final saveButton = find.widgetWithText(ElevatedButton, '儲存變更');
      final button = tester.widget<ElevatedButton>(saveButton);
      expect(button.onPressed, isNull);
    });
  });
}
