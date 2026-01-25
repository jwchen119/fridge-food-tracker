import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/error/app_error.dart';
import '../../core/permissions/permission_handler.dart';
import '../../domain/entities/custom_category.dart';
import '../../domain/entities/food_item.dart';
import '../../domain/services/input_handler.dart';
import '../../domain/services/image_processor.dart';
import '../../domain/repositories/food_repository.dart';
import '../../data/services/input_handler_impl.dart';
import '../../data/services/image_processor_impl.dart';
import '../providers/category_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/error_display.dart';

/// 輸入方式列舉
enum InputMethod {
  /// 拍照輸入
  camera,

  /// 文字輸入
  text,
}

/// 新增食品頁面
///
/// 提供兩種輸入方式：拍照、文字。
/// 允許用戶輸入食品名稱、選擇保存期限、分類和預警天數。
///
/// Validates: Requirements 1.1, 1.3, 1.7, 2.1, 2.2, 2.3, 2.4, 7.1, 7.3, 7.4
class AddFoodScreen extends StatefulWidget {
  /// 輸入處理器，用於相機功能
  final InputHandler? inputHandler;

  /// 圖片處理器，用於壓縮圖片
  final ImageProcessor? imageProcessor;

  /// 食品儲存庫，用於儲存食品資料
  final FoodRepository? foodRepository;

  const AddFoodScreen({
    super.key,
    this.inputHandler,
    this.imageProcessor,
    this.foodRepository,
  });

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  /// 食品名稱輸入控制器
  final TextEditingController _nameController = TextEditingController();

  /// 預警天數輸入控制器
  final TextEditingController _warningDaysController = TextEditingController();

  /// 食品名稱焦點節點
  final FocusNode _nameFocusNode = FocusNode();

  /// 當前選擇的輸入方式
  InputMethod _selectedInputMethod = InputMethod.text;

  /// 拍攝的照片路徑
  String? _imagePath;

  /// 是否正在處理中（拍照）
  bool _isProcessing = false;

  /// 是否正在儲存中
  bool _isSaving = false;

  /// 錯誤訊息
  String? _errorMessage;

  /// 當前錯誤（用於顯示重試選項）
  AppError? _currentError;

  /// 選擇的保存期限日期
  DateTime? _selectedExpiryDate;

  /// 選擇的食品分類（使用自訂分類）
  CustomCategory? _selectedCategory;

  /// 預警天數（會從設定讀取預設值）
  int _warningDays = 3;

  /// 是否已初始化預警天數
  bool _warningDaysInitialized = false;

  /// 實際使用的 InputHandler
  late InputHandler _inputHandler;

  /// 實際使用的 ImageProcessor
  late ImageProcessor _imageProcessor;

  /// 實際使用的 FoodRepository
  FoodRepository? _foodRepository;

  /// 權限處理器
  final AppPermissionHandler _permissionHandler = AppPermissionHandler();

  @override
  void initState() {
    super.initState();
    
    // 初始化 ImageProcessor
    _imageProcessor = widget.imageProcessor ?? ImageProcessorImpl();
    
    // 初始化 InputHandler，整合 ImageProcessor
    // Validates: Requirements 1.1, 1.2
    _inputHandler = widget.inputHandler ?? InputHandlerImpl(
      imageProcessor: _imageProcessor,
    );
    
    // 設定 FoodRepository
    _foodRepository = widget.foodRepository;

    // 載入分類資料
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  /// 載入分類資料
  Future<void> _loadCategories() async {
    final categoryProvider = context.read<CategoryProvider>();
    await categoryProvider.loadAll();
    
    // 設定預設分類（其他）
    if (categoryProvider.categories.isNotEmpty && mounted) {
      final defaultCategory = categoryProvider.categories.firstWhere(
        (c) => c.name == '其他',
        orElse: () => categoryProvider.categories.first,
      );
      setState(() {
        _selectedCategory = defaultCategory;
      });
      _updateExpiryDateFromCategory(defaultCategory);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 從設定讀取預設預警天數（只在第一次時讀取）
    if (!_warningDaysInitialized) {
      final settingsProvider = context.read<SettingsProvider>();
      _warningDays = settingsProvider.defaultWarningDays;
      _warningDaysController.text = _warningDays.toString();
      _warningDaysInitialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _warningDaysController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('新增食品'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 輸入方式選擇區塊
            _buildInputMethodSection(),
            const SizedBox(height: 24),

            // 拍攝的照片顯示區塊
            if (_imagePath != null) ...[
              _buildCapturedImageSection(),
              const SizedBox(height: 16),
            ],

            // 食品名稱輸入區塊
            _buildFoodNameSection(),
            const SizedBox(height: 16),

            // 錯誤訊息顯示
            if (_errorMessage != null) _buildErrorMessage(),

            // 分類選擇區塊
            _buildCategorySection(),
            const SizedBox(height: 24),

            // 保存期限選擇區塊
            _buildExpiryDateSection(),
            const SizedBox(height: 24),

            // 預警天數設定區塊
            _buildWarningDaysSection(),
            const SizedBox(height: 32),

            // 儲存按鈕
            _buildSaveButton(),
          ],
        ),
      ),
    );
  }

  /// 根據分類更新建議保存期限
  ///
  /// 當用戶選擇分類時，自動填入該分類的建議保存天數
  ///
  /// Validates: Requirements 7.3, 7.4
  void _updateExpiryDateFromCategory(CustomCategory category) {
    final suggestedDays = category.suggestedDays;
    final today = DateTime.now();
    final suggestedDate = DateTime(
      today.year,
      today.month,
      today.day + suggestedDays,
    );
    setState(() {
      _selectedExpiryDate = suggestedDate;
    });
  }

  /// 建立拍攝照片顯示區塊
  ///
  /// 顯示用戶拍攝的食品照片，並提供重新拍攝按鈕
  ///
  /// Validates: Requirement 1.1
  Widget _buildCapturedImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '食品照片',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  minHeight: 150,
                  maxHeight: 300,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.file(
                  File(_imagePath!),
                  width: double.infinity,
                  fit: BoxFit.contain, // 保持原始比例，不裁切
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: double.infinity,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 8),
                          Text(
                            '無法載入照片',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            // 重新拍攝按鈕
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: _isProcessing ? null : _handleCameraInput,
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            // 刪除照片按鈕
            Positioned(
              top: 8,
              left: 8,
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _imagePath = null;
                    });
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 建立儲存按鈕
  ///
  /// 驗證輸入並儲存食品項目到資料庫
  ///
  /// Validates: Requirement 1.7
  Widget _buildSaveButton() {
    final isValid = _validateForm();
    
    return ElevatedButton(
      onPressed: isValid && !_isSaving ? _saveFood : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        disabledBackgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        disabledForegroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      child: _isSaving
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Text(
              '儲存食品',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }

  /// 驗證表單是否有效
  bool _validateForm() {
    // 如果有照片，名稱可以為空；如果沒有照片，名稱必填
    final hasImage = _imagePath != null && _imagePath!.isNotEmpty;
    final hasName = _nameController.text.trim().isNotEmpty;
    
    if (!hasImage && !hasName) {
      // 沒有照片也沒有名稱，無效
      return false;
    }
    // 保存期限必須已選擇
    if (_selectedExpiryDate == null) {
      return false;
    }
    return true;
  }

  /// 儲存食品項目
  ///
  /// 建立 FoodItem 並儲存到資料庫，然後導航回食品清單
  /// 提供詳細的錯誤訊息和重試選項
  ///
  /// Validates: Requirement 1.7, 錯誤處理
  Future<void> _saveFood() async {
    if (_foodRepository == null) {
      final appError = AppError.fromType(AppErrorType.databaseInitFailed);
      setState(() {
        _errorMessage = appError.message;
        _currentError = appError;
      });
      return;
    }

    if (!_validateForm()) {
      setState(() {
        _errorMessage = '請拍照或填寫食品名稱，並選擇保存期限';
        _currentError = null;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _currentError = null;
    });

    try {
      // 決定食品名稱：如果有輸入名稱就用輸入的，否則用預設名稱
      String foodName = _nameController.text.trim();
      if (foodName.isEmpty) {
        // 使用分類名稱 + 時間戳作為預設名稱
        final timestamp = DateTime.now();
        final timeStr = '${timestamp.month}/${timestamp.day} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
        final categoryName = _selectedCategory?.name ?? '其他';
        foodName = '$categoryName ($timeStr)';
      }
      
      // 建立 FoodItem（使用分類名稱作為 category 字串）
      final foodItem = FoodItem(
        name: foodName,
        imagePath: _imagePath,
        expiryDate: _selectedExpiryDate!,
        warningDays: _warningDays,
        categoryName: _selectedCategory?.name ?? '其他',
        createdAt: DateTime.now(),
      );

      // 儲存到資料庫
      await _foodRepository!.insertFood(foodItem);

      // 導航回食品清單
      if (mounted) {
        Navigator.of(context).pop(true); // 返回 true 表示已新增食品
      }
    } catch (e) {
      final appError = AppError.fromType(AppErrorType.databaseWriteFailed, originalError: e);
      setState(() {
        _errorMessage = appError.message;
        _currentError = appError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  /// 建立分類選擇區塊
  ///
  /// 提供下拉選單讓用戶選擇食品分類，並顯示快速選擇詞條
  ///
  /// Validates: Requirement 7.1
  Widget _buildCategorySection() {
    return Consumer<CategoryProvider>(
      builder: (context, categoryProvider, child) {
        final categories = categoryProvider.categories;
        
        if (categories.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '食品分類',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            DropdownMenu<CustomCategory>(
              initialSelection: _selectedCategory,
              expandedInsets: EdgeInsets.zero,
              leadingIcon: const Icon(Icons.category),
              dropdownMenuEntries: categories.map((category) {
                return DropdownMenuEntry<CustomCategory>(
                  value: category,
                  label: category.name,
                );
              }).toList(),
              onSelected: (CustomCategory? newCategory) {
                if (newCategory != null) {
                  setState(() {
                    _selectedCategory = newCategory;
                  });
                  // 根據分類自動填入建議保存期限
                  _updateExpiryDateFromCategory(newCategory);
                }
              },
            ),
            if (_selectedCategory != null) ...[
              const SizedBox(height: 4),
              Text(
                '建議保存天數：${_selectedCategory!.suggestedDays} 天',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
              const SizedBox(height: 12),
              // 快速選擇詞條
              _buildQuickPresetSection(categoryProvider),
            ],
          ],
        );
      },
    );
  }

  /// 建立快速選擇詞條區塊
  Widget _buildQuickPresetSection(CategoryProvider categoryProvider) {
    if (_selectedCategory?.id == null) return const SizedBox.shrink();
    
    final presets = categoryProvider.getPresetsForCategory(_selectedCategory!.id!);
    
    if (presets.isEmpty) {
      return Text(
        '此分類尚無快速選擇詞條',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '快速選擇',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade600,
              ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: presets.map((preset) {
            final isSelected = _nameController.text == preset.name;
            return ActionChip(
              label: Text(preset.name),
              backgroundColor: isSelected
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              onPressed: () {
                setState(() {
                  _nameController.text = preset.name;
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  /// 建立保存期限選擇區塊
  ///
  /// 提供日期選擇器讓用戶選擇保存期限
  ///
  /// Validates: Requirements 2.1, 2.2, 2.3
  Widget _buildExpiryDateSection() {
    final dateText = _selectedExpiryDate != null
        ? '${_selectedExpiryDate!.year}/${_selectedExpiryDate!.month.toString().padLeft(2, '0')}/${_selectedExpiryDate!.day.toString().padLeft(2, '0')}'
        : '請選擇日期';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '保存期限',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _showDatePicker,
          child: InputDecorator(
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.calendar_today),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateText,
                  style: TextStyle(
                    color: _selectedExpiryDate != null
                        ? null
                        : Colors.grey.shade600,
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down,
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ),
        ),
        if (_selectedExpiryDate != null) ...[
          const SizedBox(height: 4),
          Text(
            _getDaysUntilExpiryText(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
        ],
      ],
    );
  }

  /// 取得距離保存期限的天數文字
  String _getDaysUntilExpiryText() {
    if (_selectedExpiryDate == null) return '';
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final expiryOnly = DateTime(
      _selectedExpiryDate!.year,
      _selectedExpiryDate!.month,
      _selectedExpiryDate!.day,
    );
    final days = expiryOnly.difference(todayOnly).inDays;
    if (days == 0) return '今天到期';
    if (days == 1) return '明天到期';
    return '距離到期還有 $days 天';
  }

  /// 顯示日期選擇器
  ///
  /// 開啟日期選擇器讓用戶選擇保存期限日期
  /// 日期不允許早於今日
  ///
  /// Validates: Requirements 2.1, 2.2, 2.3
  Future<void> _showDatePicker() async {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _selectedExpiryDate ?? todayOnly,
      firstDate: todayOnly, // 不允許選擇早於今日的日期
      lastDate: DateTime(today.year + 5), // 最多可選擇 5 年後
      helpText: '選擇保存期限',
      cancelText: '取消',
      confirmText: '確認',
      errorFormatText: '日期格式錯誤',
      errorInvalidText: '日期不可早於今日',
    );

    if (selectedDate != null) {
      // 驗證日期不早於今日
      if (_validateDate(selectedDate)) {
        setState(() {
          _selectedExpiryDate = selectedDate;
          _errorMessage = null;
        });
      } else {
        // 顯示警告訊息
        setState(() {
          _errorMessage = '保存期限不可早於今日，請重新選擇';
        });
      }
    }
  }

  /// 驗證日期是否有效（不早於今日）
  ///
  /// Validates: Requirement 2.2
  bool _validateDate(DateTime date) {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    return !dateOnly.isBefore(todayOnly);
  }

  /// 建立預警天數設定區塊
  ///
  /// 允許用戶設定預警天數（預設為 3 天）
  ///
  /// Validates: Requirement 2.4
  Widget _buildWarningDaysSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '預警天數',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _warningDaysController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notifications_active),
                  hintText: '3',
                  suffixText: '天',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final days = int.tryParse(value);
                  if (days != null && days >= 0) {
                    setState(() {
                      _warningDays = days;
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            // 快速選擇按鈕
            _WarningDaysQuickButton(
              days: 1,
              isSelected: _warningDays == 1,
              onTap: () => _setWarningDays(1),
            ),
            const SizedBox(width: 4),
            _WarningDaysQuickButton(
              days: 3,
              isSelected: _warningDays == 3,
              onTap: () => _setWarningDays(3),
            ),
            const SizedBox(width: 4),
            _WarningDaysQuickButton(
              days: 7,
              isSelected: _warningDays == 7,
              onTap: () => _setWarningDays(7),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '在保存期限前 $_warningDays 天收到提醒通知',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade600,
              ),
        ),
      ],
    );
  }

  /// 設定預警天數
  void _setWarningDays(int days) {
    setState(() {
      _warningDays = days;
      _warningDaysController.text = days.toString();
    });
  }

  /// 建立輸入方式選擇區塊
  ///
  /// 提供兩種輸入方式的選擇按鈕：拍照、文字
  ///
  /// Validates: Requirements 1.1, 1.3
  Widget _buildInputMethodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '選擇輸入方式',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // 拍照按鈕 - Validates: Requirement 1.1
            Expanded(
              child: _InputMethodButton(
                icon: Icons.camera_alt,
                label: '拍照',
                isSelected: _selectedInputMethod == InputMethod.camera,
                isProcessing: _isProcessing && _selectedInputMethod == InputMethod.camera,
                onTap: _isProcessing ? null : () => _selectInputMethod(InputMethod.camera),
              ),
            ),
            const SizedBox(width: 8),
            // 文字輸入按鈕 - Validates: Requirement 1.3
            Expanded(
              child: _InputMethodButton(
                icon: Icons.edit,
                label: '文字',
                isSelected: _selectedInputMethod == InputMethod.text,
                isProcessing: false,
                onTap: _isProcessing ? null : () => _selectInputMethod(InputMethod.text),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 建立食品名稱輸入區塊
  ///
  /// Validates: Requirement 1.3
  Widget _buildFoodNameSection() {
    final hasImage = _imagePath != null && _imagePath!.isNotEmpty;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '食品名稱',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (hasImage) ...[
              const SizedBox(width: 8),
              Text(
                '(選填)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          focusNode: _nameFocusNode,
          decoration: InputDecoration(
            hintText: hasImage ? '可留空，將自動命名' : '請輸入食品名稱',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.fastfood),
            suffixIcon: _nameController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _nameController.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  /// 建立錯誤訊息顯示
  ///
  /// 使用統一的 ErrorDisplay Widget 顯示錯誤訊息，
  /// 支援重試按鈕和替代方案提示。
  ///
  /// Validates: Requirements 1.5, 錯誤處理
  Widget _buildErrorMessage() {
    if (_currentError != null) {
      return ErrorDisplay.fromAppError(
        error: _currentError!,
        onRetry: _currentError!.isRetryable ? _handleRetry : null,
        onAlternative: _currentError!.alternativeSuggestion != null
            ? () => _handleTextInput()
            : null,
        alternativeButtonText: '使用文字輸入',
        onDismiss: () => setState(() {
          _errorMessage = null;
          _currentError = null;
        }),
      );
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => _errorMessage = null),
            color: Colors.red.shade700,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  /// 處理重試操作
  ///
  /// 根據當前選擇的輸入方式重試操作。
  ///
  /// Validates: Requirements 1.5
  void _handleRetry() {
    setState(() {
      _errorMessage = null;
      _currentError = null;
    });
    
    switch (_selectedInputMethod) {
      case InputMethod.camera:
        _handleCameraInput();
        break;
      case InputMethod.text:
        _handleTextInput();
        break;
    }
  }

  /// 選擇輸入方式
  ///
  /// 根據選擇的輸入方式執行對應的操作：
  /// - 拍照：開啟相機 (Requirement 1.1)
  /// - 文字：聚焦到文字輸入欄位 (Requirement 1.3)
  void _selectInputMethod(InputMethod method) {
    setState(() {
      _selectedInputMethod = method;
      _errorMessage = null;
    });

    switch (method) {
      case InputMethod.camera:
        _handleCameraInput();
        break;
      case InputMethod.text:
        _handleTextInput();
        break;
    }
  }

  /// 處理拍照輸入
  ///
  /// 開啟相機並允許用戶拍攝食品照片
  /// 整合 ImageProcessor 進行圖片壓縮
  /// 提供詳細的錯誤訊息和重試選項
  /// 先檢查並請求相機權限
  ///
  /// Validates: Requirement 1.1, 1.2, 錯誤處理
  Future<void> _handleCameraInput() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _currentError = null;
    });

    try {
      // 先檢查並請求相機權限
      // Validates: Requirement 1.1 - 相機權限處理
      final permissionResult = await _permissionHandler.requestPermission(
        AppPermission.camera,
        context: context,
        showRationale: true,
      );

      if (!permissionResult.isGranted) {
        // 權限被拒絕，顯示錯誤訊息
        final appError = AppError.fromType(AppErrorType.cameraPermissionDenied);
        setState(() {
          _errorMessage = appError.message;
          _currentError = appError;
          _isProcessing = false;
        });
        return;
      }

      final imagePath = await _inputHandler.captureImage();
      if (imagePath != null) {
        setState(() {
          _imagePath = imagePath;
        });
      }
      // User cancelled - no error message needed
    } on CameraException catch (e) {
      // Handle specific camera errors with retry option
      final appError = e.toAppError();
      setState(() {
        _errorMessage = appError.message;
        _currentError = appError;
      });
    } catch (e) {
      // Handle unexpected errors
      final appError = AppError.fromType(AppErrorType.cameraCaptureFailed, originalError: e);
      setState(() {
        _errorMessage = appError.message;
        _currentError = appError;
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  /// 處理文字輸入
  ///
  /// 聚焦到文字輸入欄位供用戶輸入食品名稱
  ///
  /// Validates: Requirement 1.3
  void _handleTextInput() {
    // 聚焦到食品名稱輸入欄位
    _nameFocusNode.requestFocus();
  }

  /// 取得當前拍攝的照片路徑
  String? get imagePath => _imagePath;

  /// 取得當前輸入的食品名稱
  String get foodName => _nameController.text;

  /// 取得當前選擇的輸入方式
  InputMethod get selectedInputMethod => _selectedInputMethod;

  /// 取得選擇的保存期限日期
  DateTime? get expiryDate => _selectedExpiryDate;

  /// 取得選擇的食品分類
  CustomCategory? get category => _selectedCategory;

  /// 取得預警天數
  int get warningDays => _warningDays;
}

/// 輸入方式選擇按鈕 Widget
class _InputMethodButton extends StatelessWidget {
  /// 按鈕圖示
  final IconData icon;

  /// 按鈕標籤
  final String label;

  /// 是否被選中
  final bool isSelected;

  /// 是否正在處理中
  final bool isProcessing;

  /// 點擊回調
  final VoidCallback? onTap;

  const _InputMethodButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isProcessing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: isSelected ? colorScheme.primaryContainer : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? colorScheme.primary : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isProcessing)
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                )
              else
                Icon(
                  icon,
                  size: 28,
                  color: isSelected ? colorScheme.primary : Colors.grey.shade600,
                ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? colorScheme.primary : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// 預警天數快速選擇按鈕 Widget
class _WarningDaysQuickButton extends StatelessWidget {
  /// 天數
  final int days;

  /// 是否被選中
  final bool isSelected;

  /// 點擊回調
  final VoidCallback onTap;

  const _WarningDaysQuickButton({
    required this.days,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: isSelected ? colorScheme.primaryContainer : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? colorScheme.primary : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Text(
            '$days天',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? colorScheme.primary : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}
