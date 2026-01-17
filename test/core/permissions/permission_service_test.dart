import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_food_tracker/core/permissions/permission_service.dart';
import 'package:fridge_food_tracker/core/permissions/permission_handler.dart';

void main() {
  group('PermissionService', () {
    late PermissionService service;

    setUp(() {
      service = PermissionService();
    });

    test('should be instantiable', () {
      expect(service, isNotNull);
    });

    test('should have getStatus method', () {
      expect(service.getStatus, isNotNull);
    });

    test('should have refreshStatus method', () {
      expect(service.refreshStatus, isNotNull);
    });

    test('should have refreshAllStatuses method', () {
      expect(service.refreshAllStatuses, isNotNull);
    });

    test('should have requestPermission method', () {
      expect(service.requestPermission, isNotNull);
    });

    test('should have requestEssentialPermissions method', () {
      expect(service.requestEssentialPermissions, isNotNull);
    });

    test('should have areEssentialPermissionsGranted method', () {
      expect(service.areEssentialPermissionsGranted, isNotNull);
    });

    test('should have isCameraPermissionGranted method', () {
      expect(service.isCameraPermissionGranted, isNotNull);
    });

    test('should have isNotificationPermissionGranted method', () {
      expect(service.isNotificationPermissionGranted, isNotNull);
    });

    test('should have showPermissionStatusDialog method', () {
      expect(service.showPermissionStatusDialog, isNotNull);
    });
  });

  group('PermissionService with custom handler', () {
    test('should accept custom handler', () {
      final customHandler = AppPermissionHandler();
      final service = PermissionService(handler: customHandler);
      expect(service, isNotNull);
    });
  });
}
