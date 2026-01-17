import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../../domain/services/image_processor.dart';

/// A function type that returns the application documents directory.
typedef DirectoryProvider = Future<Directory> Function();

/// Implementation of [ImageProcessor] that handles image compression and storage.
///
/// This implementation:
/// - Compresses images to a maximum of 800x800 pixels
/// - Saves images in JPEG format with 70% quality
/// - Stores images in the app's private documents directory (not user's photo gallery)
/// - Handles image deletion when food items are removed
class ImageProcessorImpl implements ImageProcessor {
  /// Maximum dimension (width or height) for compressed images.
  static const int maxDimension = 800;

  /// JPEG compression quality (0-100).
  static const int jpegQuality = 70;

  /// Subdirectory name for storing food images.
  static const String imageSubdirectory = 'food_images';

  /// Provider for the application documents directory.
  /// Can be overridden for testing purposes.
  final DirectoryProvider _directoryProvider;

  /// Creates an [ImageProcessorImpl] with an optional custom directory provider.
  ///
  /// If no [directoryProvider] is specified, uses [getApplicationDocumentsDirectory]
  /// from the path_provider package.
  ImageProcessorImpl({DirectoryProvider? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  @override
  Future<String> compressAndSaveImage(String sourcePath) async {
    // Read the source image file
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Source image file not found', sourcePath);
    }

    final bytes = await sourceFile.readAsBytes();

    // Decode the image
    final originalImage = img.decodeImage(bytes);
    if (originalImage == null) {
      throw const FormatException('Failed to decode image');
    }

    // Resize the image if necessary (maintaining aspect ratio)
    final resizedImage = _resizeImage(originalImage);

    // Encode as JPEG with specified quality
    final compressedBytes = img.encodeJpg(resizedImage, quality: jpegQuality);

    // Get the app's documents directory and create subdirectory for images
    final appDir = await _directoryProvider();
    final imageDir = Directory(path.join(appDir.path, imageSubdirectory));

    // Create the directory if it doesn't exist
    if (!await imageDir.exists()) {
      await imageDir.create(recursive: true);
    }

    // Generate a unique filename using timestamp and random suffix
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final filename = 'food_$timestamp.jpg';
    final destinationPath = path.join(imageDir.path, filename);

    // Write the compressed image to the destination
    final destinationFile = File(destinationPath);
    await destinationFile.writeAsBytes(compressedBytes);

    return destinationPath;
  }

  @override
  Future<void> deleteImage(String imagePath) async {
    final file = File(imagePath);

    // Only attempt to delete if the file exists
    // This makes the operation idempotent
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Resizes an image to fit within [maxDimension] x [maxDimension] pixels
  /// while maintaining the original aspect ratio.
  ///
  /// If the image is already smaller than the maximum dimensions,
  /// it is returned unchanged.
  img.Image _resizeImage(img.Image image) {
    final width = image.width;
    final height = image.height;

    // If image is already within bounds, return as-is
    if (width <= maxDimension && height <= maxDimension) {
      return image;
    }

    // Calculate new dimensions maintaining aspect ratio
    int newWidth;
    int newHeight;

    if (width > height) {
      // Landscape orientation
      newWidth = maxDimension;
      newHeight = (height * maxDimension / width).round();
    } else {
      // Portrait or square orientation
      newHeight = maxDimension;
      newWidth = (width * maxDimension / height).round();
    }

    // Resize the image using high-quality interpolation
    return img.copyResize(
      image,
      width: newWidth,
      height: newHeight,
      interpolation: img.Interpolation.linear,
    );
  }
}
