# 鮮食管家

一款幫助你管理冰箱食品保存期限的 Flutter APP。

## 功能特色

- 📷 拍照記錄食品
- 📅 設定保存期限與預警天數
- 🔔 每日通知提醒即將過期的食品
- 🏷️ 食品分類管理
- 🌙 支援深色模式
- 📱 支援 Android 10+ (API 29+)

## 截圖

（待補充）

## 安裝

### 從原始碼編譯

1. 確保已安裝 [Flutter SDK](https://flutter.dev/docs/get-started/install)
2. Clone 此專案
   ```bash
   git clone https://github.com/your-username/fridge-food-tracker.git
   cd fridge-food-tracker
   ```
3. 安裝依賴
   ```bash
   flutter pub get
   ```
4. 執行 APP
   ```bash
   flutter run
   ```

### 編譯 Release APK

```bash
flutter build apk --release --target-platform android-arm,android-arm64
```

APK 會產生在 `build/app/outputs/flutter-apk/app-release.apk`

## 專案結構

```
lib/
├── core/           # 核心功能（錯誤處理、權限管理）
├── data/           # 資料層（資料庫、服務實作）
├── domain/         # 領域層（實體、介面定義）
└── presentation/   # 展示層（畫面、狀態管理）
```

## 技術棧

- Flutter 3.x
- Provider（狀態管理）
- SQLite（本地資料庫）
- flutter_local_notifications（本地通知）
- android_alarm_manager_plus（背景排程）

## 授權

MIT License
