# 鮮食管家

一款幫助你管理冰箱食品保存期限的 Flutter APP。

## 功能特色

### 食品管理
- 📷 拍照記錄食品（支援新增時拍照或編輯時補拍）
- 📅 設定保存期限與預警天數
- 🏷️ 食品分類管理（蔬果、肉類、海鮮、乳製品等）
- ✏️ 編輯食品資訊（名稱、分類、期限、照片）
- �️ 批次刪除與清除過期食品

### 照片預覽
- 🔍 點擊照片放大預覽
- 👆 雙指縮放（Pinch to Zoom）
- 👆👆 雙擊放大至點擊位置
- 🖼️ 支援拖曳平移查看細節

### 通知提醒
- 🔔 每日通知提醒即將過期的食品
- ⏰ 自訂通知時間
- 📱 支援通知快速操作

### 個人化設定
- 🌙 支援深色模式（淺色/深色/跟隨系統）
- ⚙️ 自訂預設預警天數
- 🔕 通知開關控制

### 系統支援
- 📱 支援 Android 10+ (API 29+)
- 🎨 Material Design 3 設計風格

## 截圖

（待補充）

## 安裝

### 從原始碼編譯

1. 確保已安裝 [Flutter SDK](https://flutter.dev/docs/get-started/install)
2. Clone 此專案
   ```bash
   git clone https://github.com/jwchen119/fridge-food-tracker.git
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
└── presentation/   # 展示層（畫面、狀態管理、Widget）
    ├── providers/  # 狀態管理
    ├── screens/    # 頁面
    └── widgets/    # 可重用元件
```

## 技術棧

- Flutter 3.x
- Provider（狀態管理）
- SQLite（本地資料庫）
- flutter_local_notifications（本地通知）
- android_alarm_manager_plus（背景排程）
- image_picker（相機功能）
- shared_preferences（設定儲存）

## 更新日誌

### v1.2.0
- 新增自訂分類管理功能
- 新增食品名稱快速輸入詞條
- 分類可設定建議保存天數
- 低性能設備圖片載入優化

### v1.1.0
- 新增照片放大預覽功能
- 支援雙指縮放與雙擊放大
- 編輯食品時可補拍或更換照片
- 優化深色模式下的 UI 顯示

### v1.0.0
- 初始版本發布
- 基本食品管理功能
- 通知提醒系統
- 深色模式支援

## 授權

MIT License
