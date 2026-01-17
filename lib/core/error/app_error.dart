/// 應用程式錯誤類型
///
/// 定義所有可能的錯誤類型，用於統一錯誤處理。
///
/// Validates: Requirements 1.5, 錯誤處理
enum AppErrorType {
  // 相機錯誤
  /// 相機權限被拒絕
  cameraPermissionDenied,
  /// 相機無法開啟
  cameraUnavailable,
  /// 拍照失敗
  cameraCaptureFailed,

  // 網路錯誤
  /// 網路連線失敗
  networkError,

  // 資料庫錯誤
  /// 資料庫初始化失敗
  databaseInitFailed,
  /// 資料寫入失敗
  databaseWriteFailed,
  /// 資料讀取失敗
  databaseReadFailed,

  // 通知錯誤
  /// 通知權限被拒絕
  notificationPermissionDenied,
  /// 背景任務排程失敗
  notificationScheduleFailed,

  // 檔案系統錯誤
  /// 儲存空間不足
  storageInsufficient,
  /// 圖片壓縮失敗
  imageCompressionFailed,
  /// 圖片刪除失敗
  imageDeletionFailed,

  // 一般錯誤
  /// 未知錯誤
  unknown,
}

/// 應用程式錯誤類別
///
/// 封裝錯誤類型和使用者友善的錯誤訊息。
///
/// Validates: Requirements 1.5, 錯誤處理
class AppError implements Exception {
  /// 錯誤類型
  final AppErrorType type;

  /// 使用者友善的錯誤訊息
  final String message;

  /// 原始錯誤（用於除錯）
  final Object? originalError;

  /// 是否可重試
  final bool isRetryable;

  /// 替代方案提示
  final String? alternativeSuggestion;

  const AppError({
    required this.type,
    required this.message,
    this.originalError,
    this.isRetryable = false,
    this.alternativeSuggestion,
  });

  @override
  String toString() => 'AppError($type): $message';

  /// 從錯誤類型建立 AppError
  factory AppError.fromType(AppErrorType type, {Object? originalError}) {
    return AppError(
      type: type,
      message: _getMessageForType(type),
      originalError: originalError,
      isRetryable: _isRetryableType(type),
      alternativeSuggestion: _getAlternativeForType(type),
    );
  }

  /// 取得錯誤類型對應的訊息
  static String _getMessageForType(AppErrorType type) {
    switch (type) {
      // 相機錯誤
      case AppErrorType.cameraPermissionDenied:
        return '相機權限被拒絕，請在設定中允許相機存取';
      case AppErrorType.cameraUnavailable:
        return '相機無法開啟，請確認相機是否正常運作';
      case AppErrorType.cameraCaptureFailed:
        return '拍照失敗，請重試';

      // 網路錯誤
      case AppErrorType.networkError:
        return '網路連線失敗，請檢查網路連線';

      // 資料庫錯誤
      case AppErrorType.databaseInitFailed:
        return '資料庫初始化失敗，請重新啟動應用程式';
      case AppErrorType.databaseWriteFailed:
        return '資料儲存失敗，請重試';
      case AppErrorType.databaseReadFailed:
        return '資料讀取失敗，請重新載入';

      // 通知錯誤
      case AppErrorType.notificationPermissionDenied:
        return '通知權限被拒絕，您將無法收到過期提醒';
      case AppErrorType.notificationScheduleFailed:
        return '通知排程失敗，下次開啟應用程式時會重新排程';

      // 檔案系統錯誤
      case AppErrorType.storageInsufficient:
        return '儲存空間不足，請清理空間後重試';
      case AppErrorType.imageCompressionFailed:
        return '圖片處理失敗，食品將不含照片';
      case AppErrorType.imageDeletionFailed:
        return '照片刪除失敗，但食品已成功刪除';

      // 一般錯誤
      case AppErrorType.unknown:
        return '發生未知錯誤，請重試';
    }
  }

  /// 判斷錯誤類型是否可重試
  static bool _isRetryableType(AppErrorType type) {
    switch (type) {
      case AppErrorType.cameraCaptureFailed:
      case AppErrorType.networkError:
      case AppErrorType.databaseWriteFailed:
      case AppErrorType.databaseReadFailed:
      case AppErrorType.storageInsufficient:
      case AppErrorType.unknown:
        return true;
      default:
        return false;
    }
  }

  /// 取得錯誤類型對應的替代方案
  static String? _getAlternativeForType(AppErrorType type) {
    switch (type) {
      case AppErrorType.cameraPermissionDenied:
      case AppErrorType.cameraUnavailable:
      case AppErrorType.cameraCaptureFailed:
        return '您可以使用文字輸入來新增食品';
      case AppErrorType.networkError:
        return '請檢查網路連線後重試';
      case AppErrorType.imageCompressionFailed:
        return '食品將以無照片方式儲存';
      default:
        return null;
    }
  }
}
