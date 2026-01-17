import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_food_tracker/domain/entities/food_item.dart';
import 'package:fridge_food_tracker/domain/entities/food_category.dart';
import 'package:fridge_food_tracker/domain/repositories/food_repository.dart';
import 'package:fridge_food_tracker/presentation/providers/food_list_provider.dart';

/// Mock FoodRepository for testing
class MockFoodRepository implements FoodRepository {
  List<FoodItem> _foods = [];

  void setFoods(List<FoodItem> foods) {
    _foods = foods;
  }

  @override
  Future<List<FoodItem>> getAllFoods() async {
    return List.from(_foods);
  }

  @override
  Future<FoodItem?> getFoodById(int id) async {
    try {
      return _foods.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int> insertFood(FoodItem food) async {
    final newId = _foods.isEmpty ? 1 : _foods.map((f) => f.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    _foods.add(food.copyWith(id: newId));
    return newId;
  }

  @override
  Future<void> updateFood(FoodItem food) async {
    final index = _foods.indexWhere((f) => f.id == food.id);
    if (index != -1) {
      _foods[index] = food;
    }
  }

  @override
  Future<void> deleteFood(int id) async {
    _foods.removeWhere((f) => f.id == id);
  }

  @override
  Future<void> deleteFoods(List<int> ids) async {
    _foods.removeWhere((f) => ids.contains(f.id));
  }

  @override
  Future<List<FoodItem>> getExpiredFoods() async {
    return _foods.where((f) => f.expiryDate.isBefore(DateTime.now())).toList();
  }

  @override
  Future<List<FoodItem>> getFoodsByCategory(FoodCategory category) async {
    return _foods.where((f) => f.category == category).toList();
  }
}


void main() {
  late MockFoodRepository mockRepository;
  late FoodListProvider provider;

  /// Test data: foods with different categories
  final testFoods = [
    FoodItem(
      id: 1,
      name: '牛肉',
      expiryDate: DateTime.now().add(const Duration(days: 2)),
      warningDays: 3,
      category: FoodCategory.meat,
      createdAt: DateTime.now(),
    ),
    FoodItem(
      id: 2,
      name: '蘋果',
      expiryDate: DateTime.now().add(const Duration(days: 5)),
      warningDays: 3,
      category: FoodCategory.vegetable,
      createdAt: DateTime.now(),
    ),
    FoodItem(
      id: 3,
      name: '牛奶',
      expiryDate: DateTime.now().add(const Duration(days: 3)),
      warningDays: 3,
      category: FoodCategory.dairy,
      createdAt: DateTime.now(),
    ),
    FoodItem(
      id: 4,
      name: '雞肉',
      expiryDate: DateTime.now().add(const Duration(days: 1)),
      warningDays: 3,
      category: FoodCategory.meat,
      createdAt: DateTime.now(),
    ),
    FoodItem(
      id: 5,
      name: '冷凍水餃',
      expiryDate: DateTime.now().add(const Duration(days: 30)),
      warningDays: 3,
      category: FoodCategory.frozen,
      createdAt: DateTime.now(),
    ),
  ];

  setUp(() {
    mockRepository = MockFoodRepository();
    // Create fresh copies of test foods for each test
    final freshTestFoods = [
      FoodItem(
        id: 1,
        name: '牛肉',
        expiryDate: DateTime.now().add(const Duration(days: 2)),
        warningDays: 3,
        category: FoodCategory.meat,
        createdAt: DateTime.now(),
      ),
      FoodItem(
        id: 2,
        name: '蘋果',
        expiryDate: DateTime.now().add(const Duration(days: 5)),
        warningDays: 3,
        category: FoodCategory.vegetable,
        createdAt: DateTime.now(),
      ),
      FoodItem(
        id: 3,
        name: '牛奶',
        expiryDate: DateTime.now().add(const Duration(days: 3)),
        warningDays: 3,
        category: FoodCategory.dairy,
        createdAt: DateTime.now(),
      ),
      FoodItem(
        id: 4,
        name: '雞肉',
        expiryDate: DateTime.now().add(const Duration(days: 1)),
        warningDays: 3,
        category: FoodCategory.meat,
        createdAt: DateTime.now(),
      ),
      FoodItem(
        id: 5,
        name: '冷凍水餃',
        expiryDate: DateTime.now().add(const Duration(days: 30)),
        warningDays: 3,
        category: FoodCategory.frozen,
        createdAt: DateTime.now(),
      ),
    ];
    mockRepository.setFoods(freshTestFoods);
    provider = FoodListProvider(repository: mockRepository);
  });

  group('FoodListProvider - Category Filter', () {
    /// Test: Initial state should have no category filter
    /// Validates: Requirements 7.2
    test('initial state should have no category filter selected', () {
      expect(provider.selectedCategory, isNull);
    });

    /// Test: Loading foods should return all foods when no filter is set
    /// Validates: Requirements 7.2
    test('should return all foods when no category filter is set', () async {
      await provider.loadFoods();

      expect(provider.foods.length, equals(5));
      expect(provider.selectedCategory, isNull);
    });

    /// Test: Setting category filter should filter foods correctly
    /// Validates: Requirements 7.2
    test('should filter foods by meat category', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.meat);

      expect(provider.selectedCategory, equals(FoodCategory.meat));
      expect(provider.foods.length, equals(2));
      expect(provider.foods.every((f) => f.category == FoodCategory.meat), isTrue);
    });

    /// Test: Setting category filter to vegetable
    /// Validates: Requirements 7.2
    test('should filter foods by vegetable category', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.vegetable);

      expect(provider.selectedCategory, equals(FoodCategory.vegetable));
      expect(provider.foods.length, equals(1));
      expect(provider.foods.first.name, equals('蘋果'));
    });

    /// Test: Setting category filter to dairy
    /// Validates: Requirements 7.2
    test('should filter foods by dairy category', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.dairy);

      expect(provider.selectedCategory, equals(FoodCategory.dairy));
      expect(provider.foods.length, equals(1));
      expect(provider.foods.first.name, equals('牛奶'));
    });

    /// Test: Setting category filter to frozen
    /// Validates: Requirements 7.2
    test('should filter foods by frozen category', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.frozen);

      expect(provider.selectedCategory, equals(FoodCategory.frozen));
      expect(provider.foods.length, equals(1));
      expect(provider.foods.first.name, equals('冷凍水餃'));
    });

    /// Test: Setting category filter to a category with no foods
    /// Validates: Requirements 7.2
    test('should return empty list when filtering by category with no foods', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.seasoning);

      expect(provider.selectedCategory, equals(FoodCategory.seasoning));
      expect(provider.foods.length, equals(0));
    });

    /// Test: Clearing category filter should show all foods
    /// Validates: Requirements 7.2
    test('should show all foods when category filter is cleared', () async {
      await provider.loadFoods();

      // First set a filter
      provider.setCategory(FoodCategory.meat);
      expect(provider.foods.length, equals(2));

      // Then clear the filter
      provider.setCategory(null);

      expect(provider.selectedCategory, isNull);
      expect(provider.foods.length, equals(5));
    });

    /// Test: Filtered foods should still be sorted by expiry date
    /// Validates: Requirements 4.1, 7.2
    test('filtered foods should be sorted by expiry date (nearest first)', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.meat);

      final foods = provider.foods;
      expect(foods.length, equals(2));
      // 雞肉 (1 day) should come before 牛肉 (2 days)
      expect(foods[0].name, equals('雞肉'));
      expect(foods[1].name, equals('牛肉'));
    });

    /// Test: Changing category filter should update the list
    /// Validates: Requirements 7.2
    test('changing category filter should update the list', () async {
      await provider.loadFoods();

      provider.setCategory(FoodCategory.meat);
      expect(provider.foods.length, equals(2));

      provider.setCategory(FoodCategory.dairy);
      expect(provider.foods.length, equals(1));
      expect(provider.foods.first.category, equals(FoodCategory.dairy));
    });
  });

  group('FoodListProvider - Multi-Select Mode', () {
    /// Test: Initial state should not be in multi-select mode
    /// Validates: Requirements 8.1
    test('initial state should not be in multi-select mode', () {
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedIds, isEmpty);
      expect(provider.selectedCount, equals(0));
    });

    /// Test: Entering multi-select mode should set the flag
    /// Validates: Requirements 8.1
    test('entering multi-select mode should set the flag', () async {
      await provider.loadFoods();

      provider.enterMultiSelectMode();

      expect(provider.isMultiSelectMode, isTrue);
      expect(provider.selectedIds, isEmpty);
    });

    /// Test: Entering multi-select mode with initial ID should select that item
    /// Validates: Requirements 8.1
    test('entering multi-select mode with initial ID should select that item', () async {
      await provider.loadFoods();

      provider.enterMultiSelectMode(initialId: 1);

      expect(provider.isMultiSelectMode, isTrue);
      expect(provider.selectedIds, contains(1));
      expect(provider.selectedCount, equals(1));
    });

    /// Test: Exiting multi-select mode should clear selection
    /// Validates: Requirements 8.1
    test('exiting multi-select mode should clear selection', () async {
      await provider.loadFoods();

      provider.enterMultiSelectMode(initialId: 1);
      provider.toggleSelection(2);
      expect(provider.selectedCount, equals(2));

      provider.exitMultiSelectMode();

      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedIds, isEmpty);
      expect(provider.selectedCount, equals(0));
    });

    /// Test: Toggle selection should add/remove items
    /// Validates: Requirements 8.2
    test('toggle selection should add and remove items', () async {
      await provider.loadFoods();
      provider.enterMultiSelectMode();

      // Add item
      provider.toggleSelection(1);
      expect(provider.isSelected(1), isTrue);
      expect(provider.selectedCount, equals(1));

      // Add another item
      provider.toggleSelection(2);
      expect(provider.isSelected(2), isTrue);
      expect(provider.selectedCount, equals(2));

      // Remove first item
      provider.toggleSelection(1);
      expect(provider.isSelected(1), isFalse);
      expect(provider.selectedCount, equals(1));
    });

    /// Test: Select all should select all foods
    /// Validates: Requirements 8.2
    test('select all should select all foods', () async {
      await provider.loadFoods();
      provider.enterMultiSelectMode();

      provider.selectAll();

      expect(provider.selectedCount, equals(5));
      for (final food in provider.foods) {
        expect(provider.isSelected(food.id!), isTrue);
      }
    });

    /// Test: Deselect all should clear selection
    /// Validates: Requirements 8.2
    test('deselect all should clear selection', () async {
      await provider.loadFoods();
      provider.enterMultiSelectMode();
      provider.selectAll();
      expect(provider.selectedCount, equals(5));

      provider.deselectAll();

      expect(provider.selectedCount, equals(0));
      expect(provider.selectedIds, isEmpty);
    });

    /// Test: Selected foods should return correct items
    /// Validates: Requirements 8.2
    test('selected foods should return correct items', () async {
      await provider.loadFoods();
      provider.enterMultiSelectMode();
      provider.toggleSelection(1);
      provider.toggleSelection(3);

      final selectedFoods = provider.selectedFoods;

      expect(selectedFoods.length, equals(2));
      expect(selectedFoods.any((f) => f.id == 1), isTrue);
      expect(selectedFoods.any((f) => f.id == 3), isTrue);
    });

    /// Test: Batch delete should remove selected foods
    /// Validates: Requirements 8.3, 8.4
    test('batch delete should remove selected foods', () async {
      await provider.loadFoods();
      provider.enterMultiSelectMode();
      provider.toggleSelection(1);
      provider.toggleSelection(2);

      final result = await provider.deleteSelectedFoods();

      expect(result, isTrue);
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.foods.length, equals(3));
      expect(provider.foods.any((f) => f.id == 1), isFalse);
      expect(provider.foods.any((f) => f.id == 2), isFalse);
    });

    /// Test: Batch delete with no selection should return false
    /// Validates: Requirements 8.3, 8.4
    test('batch delete with no selection should return false', () async {
      await provider.loadFoods();
      provider.enterMultiSelectMode();

      final result = await provider.deleteSelectedFoods();

      expect(result, isFalse);
      expect(provider.foods.length, equals(5));
    });

    /// Test: Multi-select should work with category filter
    /// Validates: Requirements 8.2, 7.2
    test('multi-select should work with category filter', () async {
      await provider.loadFoods();
      provider.setCategory(FoodCategory.meat);
      provider.enterMultiSelectMode();

      provider.selectAll();

      // Should only select meat items (2 items)
      expect(provider.selectedCount, equals(2));
      for (final food in provider.foods) {
        expect(food.category, equals(FoodCategory.meat));
        expect(provider.isSelected(food.id!), isTrue);
      }
    });
  });

  group('FoodListProvider - Clear Expired Foods', () {
    /// Test data: foods with some expired items
    late List<FoodItem> foodsWithExpired;

    setUp(() {
      foodsWithExpired = [
        FoodItem(
          id: 1,
          name: '過期牛肉',
          expiryDate: DateTime.now().subtract(const Duration(days: 3)),
          warningDays: 3,
          category: FoodCategory.meat,
          createdAt: DateTime.now(),
        ),
        FoodItem(
          id: 2,
          name: '新鮮蘋果',
          expiryDate: DateTime.now().add(const Duration(days: 5)),
          warningDays: 3,
          category: FoodCategory.vegetable,
          createdAt: DateTime.now(),
        ),
        FoodItem(
          id: 3,
          name: '過期牛奶',
          expiryDate: DateTime.now().subtract(const Duration(days: 1)),
          warningDays: 3,
          category: FoodCategory.dairy,
          createdAt: DateTime.now(),
        ),
        FoodItem(
          id: 4,
          name: '新鮮雞肉',
          expiryDate: DateTime.now().add(const Duration(days: 1)),
          warningDays: 3,
          category: FoodCategory.meat,
          createdAt: DateTime.now(),
        ),
        FoodItem(
          id: 5,
          name: '過期優格',
          expiryDate: DateTime.now().subtract(const Duration(days: 5)),
          warningDays: 3,
          category: FoodCategory.dairy,
          createdAt: DateTime.now(),
        ),
      ];
      mockRepository.setFoods(foodsWithExpired);
      provider = FoodListProvider(repository: mockRepository);
    });

    /// Test: getExpiredFoods should return only expired foods
    /// Validates: Requirements 8.6
    test('getExpiredFoods should return only expired foods', () async {
      await provider.loadFoods();

      final expiredFoods = await provider.getExpiredFoods();

      expect(expiredFoods.length, equals(3));
      expect(expiredFoods.every((f) => f.expiryDate.isBefore(DateTime.now())), isTrue);
      expect(expiredFoods.any((f) => f.name == '過期牛肉'), isTrue);
      expect(expiredFoods.any((f) => f.name == '過期牛奶'), isTrue);
      expect(expiredFoods.any((f) => f.name == '過期優格'), isTrue);
    });

    /// Test: getExpiredFoods should return empty list when no expired foods
    /// Validates: Requirements 8.6
    test('getExpiredFoods should return empty list when no expired foods', () async {
      // Set up repository with only fresh foods
      final freshFoods = [
        FoodItem(
          id: 1,
          name: '新鮮牛肉',
          expiryDate: DateTime.now().add(const Duration(days: 3)),
          warningDays: 3,
          category: FoodCategory.meat,
          createdAt: DateTime.now(),
        ),
      ];
      mockRepository.setFoods(freshFoods);
      provider = FoodListProvider(repository: mockRepository);
      await provider.loadFoods();

      final expiredFoods = await provider.getExpiredFoods();

      expect(expiredFoods, isEmpty);
    });

    /// Test: clearAllExpiredFoods should remove all expired foods
    /// Validates: Requirements 8.7
    test('clearAllExpiredFoods should remove all expired foods', () async {
      await provider.loadFoods();
      expect(provider.foods.length, equals(5));

      final result = await provider.clearAllExpiredFoods();

      expect(result, isTrue);
      expect(provider.foods.length, equals(2));
      // Only fresh foods should remain
      expect(provider.foods.any((f) => f.name == '新鮮蘋果'), isTrue);
      expect(provider.foods.any((f) => f.name == '新鮮雞肉'), isTrue);
      // Expired foods should be removed
      expect(provider.foods.any((f) => f.name == '過期牛肉'), isFalse);
      expect(provider.foods.any((f) => f.name == '過期牛奶'), isFalse);
      expect(provider.foods.any((f) => f.name == '過期優格'), isFalse);
    });

    /// Test: clearAllExpiredFoods should return true when no expired foods
    /// Validates: Requirements 8.7
    test('clearAllExpiredFoods should return true when no expired foods', () async {
      // Set up repository with only fresh foods
      final freshFoods = [
        FoodItem(
          id: 1,
          name: '新鮮牛肉',
          expiryDate: DateTime.now().add(const Duration(days: 3)),
          warningDays: 3,
          category: FoodCategory.meat,
          createdAt: DateTime.now(),
        ),
      ];
      mockRepository.setFoods(freshFoods);
      provider = FoodListProvider(repository: mockRepository);
      await provider.loadFoods();

      final result = await provider.clearAllExpiredFoods();

      expect(result, isTrue);
      expect(provider.foods.length, equals(1));
    });

    /// Test: clearAllExpiredFoods should not affect non-expired foods
    /// Validates: Requirements 8.7
    test('clearAllExpiredFoods should not affect non-expired foods', () async {
      await provider.loadFoods();
      final initialFreshFoods = provider.foods.where(
        (f) => !f.expiryDate.isBefore(DateTime.now())
      ).toList();

      await provider.clearAllExpiredFoods();

      // All fresh foods should still be present
      for (final freshFood in initialFreshFoods) {
        expect(provider.foods.any((f) => f.id == freshFood.id), isTrue);
      }
    });

    /// Test: clearAllExpiredFoods should work with category filter active
    /// Validates: Requirements 8.7, 7.2
    test('clearAllExpiredFoods should clear all expired foods regardless of category filter', () async {
      await provider.loadFoods();
      provider.setCategory(FoodCategory.meat);

      final result = await provider.clearAllExpiredFoods();

      expect(result, isTrue);
      // Clear filter to check all foods
      provider.setCategory(null);
      expect(provider.foods.length, equals(2));
      // All expired foods should be removed, not just meat
      expect(provider.foods.any((f) => f.name == '過期牛肉'), isFalse);
      expect(provider.foods.any((f) => f.name == '過期牛奶'), isFalse);
      expect(provider.foods.any((f) => f.name == '過期優格'), isFalse);
    });
  });
}
