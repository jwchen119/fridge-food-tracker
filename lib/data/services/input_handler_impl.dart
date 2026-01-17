import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/services/input_handler.dart';
import '../../domain/services/image_processor.dart';
import '../../core/error/app_error.dart';

/// Exception thrown when camera capture fails.
///
/// Validates: Requirements 1.5, 錯誤處理
class CameraException implements Exception {
  /// The type of error that occurred.
  final CameraErrorType errorType;

  /// A human-readable error message.
  final String message;

  CameraException(this.errorType, this.message);

  @override
  String toString() => 'CameraException: $message';

  /// Convert to AppError for unified error handling.
  AppError toAppError() {
    switch (errorType) {
      case CameraErrorType.permissionDenied:
        return AppError.fromType(AppErrorType.cameraPermissionDenied, originalError: this);
      case CameraErrorType.cameraUnavailable:
        return AppError.fromType(AppErrorType.cameraUnavailable, originalError: this);
      case CameraErrorType.captureFailed:
        return AppError.fromType(AppErrorType.cameraCaptureFailed, originalError: this);
      case CameraErrorType.unknown:
        return AppError.fromType(AppErrorType.unknown, originalError: this);
    }
  }
}

/// Types of camera errors.
///
/// Validates: 錯誤處理
enum CameraErrorType {
  /// Camera permission was denied.
  permissionDenied,

  /// Camera is not available on this device.
  cameraUnavailable,

  /// Failed to capture image.
  captureFailed,

  /// An unknown error occurred.
  unknown,
}

/// Implementation of [InputHandler] that handles camera capture.
///
/// This implementation:
/// - Uses [ImagePicker] to capture photos from the device camera
/// - Integrates with [ImageProcessor] to compress captured images
/// - Photos are captured directly without saving to the user's gallery
class InputHandlerImpl implements InputHandler {
  /// The image picker instance for camera operations.
  final ImagePicker _imagePicker;

  /// The image processor for compressing captured images.
  final ImageProcessor _imageProcessor;

  /// Creates an [InputHandlerImpl] with the required dependencies.
  ///
  /// [imageProcessor] is used to compress captured images before saving.
  /// [imagePicker] can be optionally provided for testing purposes.
  InputHandlerImpl({
    required ImageProcessor imageProcessor,
    ImagePicker? imagePicker,
  })  : _imageProcessor = imageProcessor,
        _imagePicker = imagePicker ?? ImagePicker();

  @override
  Future<String?> captureImage() async {
    try {
      // Open the camera and capture an image
      // Using ImageSource.camera to directly open the camera
      // requestFullMetadata: false to avoid unnecessary permission requests
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        requestFullMetadata: false,
      );

      // Return null if user cancelled the camera operation
      if (pickedFile == null) {
        return null;
      }

      // Compress and save the captured image using ImageProcessor
      // This ensures the image is:
      // - Compressed to max 800x800 pixels
      // - Saved as JPEG with 70% quality
      // - Stored in the app's private directory (not user's gallery)
      final String compressedImagePath =
          await _imageProcessor.compressAndSaveImage(pickedFile.path);

      return compressedImagePath;
    } on PlatformException catch (e) {
      // Handle platform-specific errors
      final errorCode = e.code.toLowerCase();
      final errorMessage = e.message?.toLowerCase() ?? '';
      
      if (errorCode.contains('permission') || 
          errorMessage.contains('permission') ||
          errorCode.contains('denied') ||
          errorMessage.contains('denied')) {
        throw CameraException(
          CameraErrorType.permissionDenied,
          '相機權限被拒絕，請在設定中允許相機存取',
        );
      }
      
      if (errorCode.contains('camera') && 
          (errorCode.contains('unavailable') || errorMessage.contains('unavailable'))) {
        throw CameraException(
          CameraErrorType.cameraUnavailable,
          '相機無法開啟，請確認相機是否正常運作',
        );
      }
      
      throw CameraException(
        CameraErrorType.captureFailed,
        '拍照失敗：${e.message ?? '未知錯誤'}',
      );
    } catch (e) {
      // Handle any other errors
      final errorString = e.toString().toLowerCase();
      
      if (errorString.contains('permission') || errorString.contains('denied')) {
        throw CameraException(
          CameraErrorType.permissionDenied,
          '相機權限被拒絕，請在設定中允許相機存取',
        );
      }
      
      if (errorString.contains('unavailable') || errorString.contains('not available')) {
        throw CameraException(
          CameraErrorType.cameraUnavailable,
          '相機無法開啟，請確認相機是否正常運作',
        );
      }
      
      throw CameraException(
        CameraErrorType.captureFailed,
        '拍照失敗，請重試',
      );
    }
  }
}
