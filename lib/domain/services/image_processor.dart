/// Abstract interface for image processing operations.
///
/// This interface defines the contract for image compression and management
/// operations used throughout the application.
abstract class ImageProcessor {
  /// Compresses and saves an image from the source path.
  ///
  /// Takes the [sourcePath] of the original image, compresses it to a maximum
  /// of 800x800 pixels with JPEG format at 70% quality, and saves it to the
  /// app's private documents directory.
  ///
  /// Returns the path to the compressed and saved image.
  ///
  /// Throws an exception if the image cannot be processed or saved.
  Future<String> compressAndSaveImage(String sourcePath);

  /// Deletes an image at the specified path.
  ///
  /// Takes the [imagePath] of the image to delete and removes it from
  /// the file system.
  ///
  /// This operation is idempotent - if the file doesn't exist, it completes
  /// successfully without throwing an error.
  Future<void> deleteImage(String imagePath);
}
