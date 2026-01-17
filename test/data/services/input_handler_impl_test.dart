import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fridge_food_tracker/data/services/input_handler_impl.dart';
import 'package:fridge_food_tracker/domain/services/image_processor.dart';

/// A mock ImagePicker for testing purposes.
class MockImagePicker extends ImagePicker {
  final XFile? mockResult;
  final bool shouldThrow;
  ImageSource? lastSource;
  bool? lastRequestFullMetadata;

  MockImagePicker({this.mockResult, this.shouldThrow = false});

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    bool requestFullMetadata = true,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
  }) async {
    lastSource = source;
    lastRequestFullMetadata = requestFullMetadata;

    if (shouldThrow) {
      throw Exception('Camera error');
    }
    return mockResult;
  }
}

/// A mock ImageProcessor for testing purposes.
class MockImageProcessor implements ImageProcessor {
  final String? compressedPath;
  final bool shouldThrow;
  String? lastSourcePath;

  MockImageProcessor({this.compressedPath, this.shouldThrow = false});

  @override
  Future<String> compressAndSaveImage(String sourcePath) async {
    lastSourcePath = sourcePath;

    if (shouldThrow) {
      throw Exception('Compression error');
    }
    return compressedPath ?? '/compressed/image.jpg';
  }

  @override
  Future<void> deleteImage(String imagePath) async {
    // Not used in these tests
  }
}

void main() {
  group('InputHandlerImpl', () {
    group('captureImage', () {
      test(
          'should return compressed image path when photo is captured successfully',
          () async {
        // Arrange
        final mockXFile = XFile('/temp/captured_image.jpg');
        final mockImagePicker = MockImagePicker(mockResult: mockXFile);
        final mockImageProcessor = MockImageProcessor(
          compressedPath: '/app/food_images/food_123.jpg',
        );

        final inputHandler = InputHandlerImpl(
          imageProcessor: mockImageProcessor,
          imagePicker: mockImagePicker,
        );

        // Act
        final result = await inputHandler.captureImage();

        // Assert
        expect(result, equals('/app/food_images/food_123.jpg'));
        expect(mockImagePicker.lastSource, equals(ImageSource.camera));
        expect(mockImagePicker.lastRequestFullMetadata, equals(false));
        expect(
            mockImageProcessor.lastSourcePath, equals('/temp/captured_image.jpg'));
      });

      test('should return null when user cancels camera operation', () async {
        // Arrange
        final mockImagePicker = MockImagePicker(mockResult: null);
        final mockImageProcessor = MockImageProcessor();

        final inputHandler = InputHandlerImpl(
          imageProcessor: mockImageProcessor,
          imagePicker: mockImagePicker,
        );

        // Act
        final result = await inputHandler.captureImage();

        // Assert
        expect(result, isNull);
        expect(mockImageProcessor.lastSourcePath, isNull);
      });

      test('should throw CameraException when camera throws an error', () async {
        // Arrange
        final mockImagePicker = MockImagePicker(shouldThrow: true);
        final mockImageProcessor = MockImageProcessor();

        final inputHandler = InputHandlerImpl(
          imageProcessor: mockImageProcessor,
          imagePicker: mockImagePicker,
        );

        // Act & Assert
        expect(
          () => inputHandler.captureImage(),
          throwsA(isA<CameraException>()),
        );
      });

      test('should throw CameraException when image compression fails', () async {
        // Arrange
        final mockXFile = XFile('/temp/captured_image.jpg');
        final mockImagePicker = MockImagePicker(mockResult: mockXFile);
        final mockImageProcessor = MockImageProcessor(shouldThrow: true);

        final inputHandler = InputHandlerImpl(
          imageProcessor: mockImageProcessor,
          imagePicker: mockImagePicker,
        );

        // Act & Assert
        expect(
          () => inputHandler.captureImage(),
          throwsA(isA<CameraException>()),
        );
      });

      test('should use ImageSource.camera for capturing images', () async {
        // Arrange
        final mockXFile = XFile('/temp/image.jpg');
        final mockImagePicker = MockImagePicker(mockResult: mockXFile);
        final mockImageProcessor = MockImageProcessor();

        final inputHandler = InputHandlerImpl(
          imageProcessor: mockImageProcessor,
          imagePicker: mockImagePicker,
        );

        // Act
        await inputHandler.captureImage();

        // Assert - Validates Requirement 1.1
        expect(mockImagePicker.lastSource, equals(ImageSource.camera));
      });

      test('should pass captured image to ImageProcessor for compression',
          () async {
        // Arrange
        const capturedPath = '/cache/photo_12345.jpg';
        final mockXFile = XFile(capturedPath);
        final mockImagePicker = MockImagePicker(mockResult: mockXFile);
        final mockImageProcessor = MockImageProcessor();

        final inputHandler = InputHandlerImpl(
          imageProcessor: mockImageProcessor,
          imagePicker: mockImagePicker,
        );

        // Act
        await inputHandler.captureImage();

        // Assert - Validates Requirement 1.2 (integration with ImageProcessor)
        expect(mockImageProcessor.lastSourcePath, equals(capturedPath));
      });
    });

    group('CameraException', () {
      test('CameraException should have correct error type and message', () {
        // Arrange & Act
        final exception = CameraException(
          CameraErrorType.permissionDenied,
          '相機權限被拒絕',
        );

        // Assert
        expect(exception.errorType, equals(CameraErrorType.permissionDenied));
        expect(exception.message, equals('相機權限被拒絕'));
        expect(exception.toString(),
            equals('CameraException: 相機權限被拒絕'));
      });

      test('CameraErrorType should have all required error types', () {
        // Assert - Validates error handling from design document
        expect(CameraErrorType.values, contains(CameraErrorType.permissionDenied));
        expect(CameraErrorType.values, contains(CameraErrorType.cameraUnavailable));
        expect(CameraErrorType.values, contains(CameraErrorType.captureFailed));
        expect(CameraErrorType.values, contains(CameraErrorType.unknown));
      });

      test('CameraErrorType.permissionDenied should be for camera permission errors', () {
        // Validates design document: 相機權限被拒絕 -> 顯示權限說明對話框
        final exception = CameraException(
          CameraErrorType.permissionDenied,
          '相機權限被拒絕，請在設定中允許相機存取',
        );
        expect(exception.errorType, equals(CameraErrorType.permissionDenied));
      });

      test('CameraErrorType.cameraUnavailable should be for camera unavailability', () {
        // Validates design document: 相機無法開啟 -> 顯示錯誤訊息，提供使用文字輸入的替代方案
        final exception = CameraException(
          CameraErrorType.cameraUnavailable,
          '相機無法開啟，請確認相機是否正常運作',
        );
        expect(exception.errorType, equals(CameraErrorType.cameraUnavailable));
      });

      test('CameraErrorType.captureFailed should be for capture failures', () {
        // Validates design document: 拍照失敗 -> 顯示錯誤訊息，允許重試
        final exception = CameraException(
          CameraErrorType.captureFailed,
          '拍照失敗，請重試',
        );
        expect(exception.errorType, equals(CameraErrorType.captureFailed));
      });
    });
  });
}
