import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/permissions/permission_service.dart';
import 'data/repositories/category_repository_impl.dart';
import 'data/repositories/food_repository_impl.dart';
import 'data/services/image_processor_impl.dart';
import 'data/services/notification_handler.dart';
import 'data/services/notification_service_impl.dart';
import 'data/services/settings_service.dart';
import 'domain/repositories/category_repository.dart';
import 'domain/repositories/food_repository.dart';
import 'domain/services/image_processor.dart';
import 'domain/services/notification_service.dart';
import 'presentation/providers/category_provider.dart';
import 'presentation/providers/food_list_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/screens/food_list_screen.dart';

/// Global navigator key for notification deep linking.
///
/// This key is used to navigate to screens from notification callbacks
/// when the app is already running.
///
/// Validates: Requirements 3.4
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Create shared instances
  final foodRepository = FoodRepositoryImpl();
  final categoryRepository = CategoryRepositoryImpl();
  final imageProcessor = ImageProcessorImpl();
  final permissionService = PermissionService();
  
  // Initialize settings service
  final settingsService = SettingsService();
  await settingsService.initialize();
  
  // Create notification service with callbacks
  late NotificationHandler notificationHandler;
  late FoodListProvider foodListProvider;
  
  final notificationService = NotificationServiceImpl(
    onNotificationTapped: (payload) {
      // Handle notification tap - navigate to food detail
      notificationHandler.handleNotificationTap(payload);
    },
    onRemoveFoodAction: (payload) {
      // Handle "Remove this food" action
      notificationHandler.handleRemoveFoodAction(payload);
    },
  );
  
  // Initialize notification service
  await notificationService.initialize();
  
  // Schedule daily expiry check with settings
  await notificationService.scheduleExpiryCheckWithSettings(
    settingsService.notificationTime.hour,
    settingsService.notificationTime.minute,
    settingsService.notificationEnabled,
  );
  
  // Create food list provider
  foodListProvider = FoodListProvider(
    repository: foodRepository,
    settingsService: settingsService,
  );
  
  // Create notification handler
  notificationHandler = NotificationHandler(
    navigatorKey: navigatorKey,
    foodRepository: foodRepository,
    notificationService: notificationService,
    imageProcessor: imageProcessor,
    onFoodDeleted: () {
      // Refresh the food list when a food item is deleted via notification
      foodListProvider.loadFoods();
    },
  );
  
  runApp(MyApp(
    foodRepository: foodRepository,
    categoryRepository: categoryRepository,
    imageProcessor: imageProcessor,
    notificationService: notificationService,
    notificationHandler: notificationHandler,
    foodListProvider: foodListProvider,
    permissionService: permissionService,
    settingsService: settingsService,
  ));
}

/// The main application widget.
///
/// Sets up providers and navigation for the app.
class MyApp extends StatefulWidget {
  /// The food repository instance.
  final FoodRepository foodRepository;
  
  /// The category repository instance.
  final CategoryRepository categoryRepository;
  
  /// The image processor instance.
  final ImageProcessor imageProcessor;
  
  /// The notification service instance.
  final NotificationService notificationService;
  
  /// The notification handler for deep linking.
  final NotificationHandler notificationHandler;
  
  /// The food list provider for state management.
  final FoodListProvider foodListProvider;
  
  /// The permission service for managing app permissions.
  final PermissionService permissionService;
  
  /// The settings service for app settings.
  final SettingsService settingsService;

  const MyApp({
    super.key,
    required this.foodRepository,
    required this.categoryRepository,
    required this.imageProcessor,
    required this.notificationService,
    required this.notificationHandler,
    required this.foodListProvider,
    required this.permissionService,
    required this.settingsService,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    // Check if app was launched from a notification
    // Use a post-frame callback to ensure the navigator is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.notificationHandler.checkInitialNotification();
      // Request notification permission at startup
      // Validates: Requirements 3.5 - 通知權限處理
      _requestNotificationPermission();
    });
  }

  /// Requests notification permission at app startup.
  ///
  /// Shows a rationale dialog explaining why notifications are needed
  /// for expiry reminders.
  ///
  /// Validates: Requirements 3.5
  Future<void> _requestNotificationPermission() async {
    final context = navigatorKey.currentContext;
    if (context != null) {
      await widget.permissionService.requestEssentialPermissions(context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provide FoodRepository for the entire app
        Provider<FoodRepository>.value(value: widget.foodRepository),
        // Provide CategoryRepository for the entire app
        Provider<CategoryRepository>.value(value: widget.categoryRepository),
        // Provide ImageProcessor for the entire app
        Provider<ImageProcessor>.value(value: widget.imageProcessor),
        // Provide NotificationService for the entire app
        Provider<NotificationService>.value(value: widget.notificationService),
        // Provide PermissionService for the entire app
        Provider<PermissionService>.value(value: widget.permissionService),
        // Provide SettingsService for the entire app
        Provider<SettingsService>.value(value: widget.settingsService),
        // Provide FoodListProvider for state management
        ChangeNotifierProvider<FoodListProvider>.value(
          value: widget.foodListProvider,
        ),
        // Provide SettingsProvider for settings state management
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(settingsService: widget.settingsService),
        ),
        // Provide CategoryProvider for category management
        ChangeNotifierProvider<CategoryProvider>(
          create: (_) => CategoryProvider(repository: widget.categoryRepository),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settingsProvider, _) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: '鮮食管家',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.teal,
                brightness: Brightness.light,
              ),
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.teal,
                brightness: Brightness.dark,
              ),
              useMaterial3: true,
            ),
            themeMode: settingsProvider.themeMode.toThemeMode,
            home: Builder(
              builder: (context) => FoodListScreen(
                foodRepository: context.read<FoodRepository>(),
              ),
            ),
          );
        },
      ),
    );
  }
}
