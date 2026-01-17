import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as path;
import 'package:fridge_food_tracker/data/services/image_processor_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ImageProcessorImpl imageProcessor;
  late Directory tempDir;
  late Directory outputDir;

  setUp(() async {
    // Create temporary directories for test images
    tempDir = await Directory.systemTemp.createTemp('image_processor_test_');
    outputDir = await Directory.systemTemp.createTemp('image_processor_output_');

    // Create ImageProcessor with custom directory provider for testing
    imageProcessor = ImageProcessorImpl(
      directoryProvider: () async => outputDir,
    );
  });

  tearDown(() async {
    // Clean up temporary directories
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    if (await outputDir.exists()) {
      await outputDir.delete(recursive: true);
    }
  });

  /// Creates a test image with the specified dimensions and saves it to a file.
  Future<String> createTestImage(int width, int height) async {
    final image = img.Image(width: width, height: height);
    // Fill with a solid color for testing
    img.fill(image, color: img.ColorRgb8(100, 150, 200));

    final bytes = img.encodePng(image);
    final filePath = path.join(tempDir.path, 'test_${width}x$height.png');
    final file = File(filePath);
    await file.writeAsBytes(bytes);
    return filePath;
  }

  group('ImageProcessorImpl', () {
    group('compressAndSaveImage', () {
      test('should compress large image to max 800x800 pixels (landscape)',
          () async {
        // Arrange: Create a large landscape image (1600x1200)
        final sourcePath = await createTestImage(1600, 1200);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify the result
        expect(resultPath, isNotEmpty);
        expect(await File(resultPath).exists(), isTrue);

        // Verify dimensions
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, lessThanOrEqualTo(800));
        expect(resultImage.height, lessThanOrEqualTo(800));
        // Landscape should have width = 800
        expect(resultImage.width, equals(800));
      });

      test('should compress large image to max 800x800 pixels (portrait)',
          () async {
        // Arrange: Create a large portrait image (1200x1600)
        final sourcePath = await createTestImage(1200, 1600);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify the result
        expect(resultPath, isNotEmpty);
        expect(await File(resultPath).exists(), isTrue);

        // Verify dimensions
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, lessThanOrEqualTo(800));
        expect(resultImage.height, lessThanOrEqualTo(800));
        // Portrait should have height = 800
        expect(resultImage.height, equals(800));
      });

      test('should not resize image already within bounds', () async {
        // Arrange: Create a small image (400x300)
        final sourcePath = await createTestImage(400, 300);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify the result
        expect(resultPath, isNotEmpty);
        expect(await File(resultPath).exists(), isTrue);

        // Verify dimensions remain the same
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, equals(400));
        expect(resultImage.height, equals(300));
      });

      test('should save image as JPEG format', () async {
        // Arrange: Create a test image
        final sourcePath = await createTestImage(500, 500);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify the file extension is .jpg
        expect(resultPath.endsWith('.jpg'), isTrue);

        // Verify it's a valid JPEG by checking magic bytes
        final resultBytes = await File(resultPath).readAsBytes();
        // JPEG files start with 0xFF 0xD8
        expect(resultBytes[0], equals(0xFF));
        expect(resultBytes[1], equals(0xD8));
      });

      test('should save image to app-specific directory', () async {
        // Arrange: Create a test image
        final sourcePath = await createTestImage(500, 500);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify the path contains the food_images subdirectory
        expect(resultPath.contains('food_images'), isTrue);
        // Verify it's within the output directory
        expect(resultPath.startsWith(outputDir.path), isTrue);
      });

      test('should throw exception for non-existent source file', () async {
        // Arrange: Use a non-existent file path
        const nonExistentPath = '/non/existent/path/image.png';

        // Act & Assert: Expect an exception
        expect(
          () => imageProcessor.compressAndSaveImage(nonExistentPath),
          throwsA(isA<FileSystemException>()),
        );
      });

      test('should handle square images correctly', () async {
        // Arrange: Create a large square image (1000x1000)
        final sourcePath = await createTestImage(1000, 1000);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify the result is 800x800
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, equals(800));
        expect(resultImage.height, equals(800));
      });

      test('should maintain aspect ratio when resizing', () async {
        // Arrange: Create a 1600x800 image (2:1 aspect ratio)
        final sourcePath = await createTestImage(1600, 800);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify aspect ratio is maintained
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, equals(800));
        expect(resultImage.height, equals(400)); // Maintains 2:1 ratio
      });

      test('should handle exactly 800x800 image without resizing', () async {
        // Arrange: Create an image exactly at the boundary (800x800)
        final sourcePath = await createTestImage(800, 800);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify dimensions remain 800x800
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, equals(800));
        expect(resultImage.height, equals(800));
      });

      test('should handle image with one dimension at 800', () async {
        // Arrange: Create an image with width at 800 but height larger (800x1200)
        final sourcePath = await createTestImage(800, 1200);

        // Act: Compress the image
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Assert: Verify height is reduced to 800, width proportionally
        final resultBytes = await File(resultPath).readAsBytes();
        final resultImage = img.decodeImage(resultBytes);
        expect(resultImage, isNotNull);
        expect(resultImage!.width, lessThanOrEqualTo(800));
        expect(resultImage.height, equals(800));
      });
    });

    group('deleteImage', () {
      test('should delete existing image file', () async {
        // Arrange: Create a test image and compress it
        final sourcePath = await createTestImage(100, 100);
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);
        expect(await File(resultPath).exists(), isTrue);

        // Act: Delete the image
        await imageProcessor.deleteImage(resultPath);

        // Assert: Verify the file no longer exists
        expect(await File(resultPath).exists(), isFalse);
      });

      test('should not throw when deleting non-existent file', () async {
        // Arrange: Use a non-existent file path
        final nonExistentPath = path.join(tempDir.path, 'non_existent.jpg');

        // Act & Assert: Should complete without throwing
        await expectLater(
          imageProcessor.deleteImage(nonExistentPath),
          completes,
        );
      });

      test('should be idempotent - multiple deletes should succeed', () async {
        // Arrange: Create and compress a test image
        final sourcePath = await createTestImage(100, 100);
        final resultPath = await imageProcessor.compressAndSaveImage(sourcePath);

        // Act: Delete multiple times
        await imageProcessor.deleteImage(resultPath);
        await imageProcessor.deleteImage(resultPath);
        await imageProcessor.deleteImage(resultPath);

        // Assert: Should complete without errors
        expect(await File(resultPath).exists(), isFalse);
      });
    });
  });
}
