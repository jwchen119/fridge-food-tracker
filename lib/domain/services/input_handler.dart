/// Abstract interface for handling user input operations.
///
/// This interface defines the contract for capturing images for food item input.
abstract class InputHandler {
  /// Captures an image using the device camera.
  ///
  /// Opens the device camera and allows the user to take a photo.
  /// The captured image is automatically compressed using the ImageProcessor
  /// before being saved.
  ///
  /// Returns the path to the compressed and saved image, or `null` if:
  /// - The user cancelled the camera operation
  /// - Camera permission was denied
  /// - An error occurred during capture
  Future<String?> captureImage();
}
