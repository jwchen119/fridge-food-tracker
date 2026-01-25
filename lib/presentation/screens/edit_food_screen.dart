import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/error/app_error.dart';
import '../../core/permissions/permission_handler.dart';
import '../../domain/entities/custom_category.dart';
import '../../domain/entities/food_item.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/services/input_handler.dart';
import '../../domain/services/image_processor.dart';
import '../../data/services/input_handler_impl.dart';
import '../../data/services/image_processor_impl.dart';
import '../providers/category_provider.dart';
import '../widgets/error_display.dart';

/// 編輯食品頁面
///
/// 允許用戶修改食品名稱、保存期限、預警天數、分類和照片。
///
/// Validates: Requirements 4.3
class EditFoodScreen extends StatefulWidget {
  /// 要編輯的食品項目
  final FoodItem food;

  /// 食品儲存庫，用於更新食品資料
  final FoodRepository foodRepository;

  /// 輸入處理器，用於相機功能
  final InputHandler? inputHandler;

  /// 圖片處理器，用於壓縮圖片
  final ImageProcessor? imageProcessor;

  const EditFoodScreen({
    super.key,
    required this.food,
    required this.foodRepository,
    this.inputHandler,
    this.imageProcessor,
  });

  @override
  State<EditFoodScreen> createState() => _EditFoodScreenState();
}

class _EditFoodScreenState extends State<EditFoodScreen> {
  /// 食品名稱輸入控制器
  late TextEditingController _nameController;

  /// 預警天數輸入控制器
  late TextEditingController _warningDaysController;

  /// 是否正在儲存中
  bool _isSaving = false;

  /// 是否正在拍照中
  bool _isCapturing = false;

  /// 錯誤訊息
  String? _errorMessage;

  /// 當前錯誤（用於顯示重試選項）
  AppError? _currentError;

  /// 選擇的保存期限日期
  late DateTime _selectedExpiryDate;

  /// 選擇的食品分類（使用自訂分類）
  CustomCategory? _selectedCategory;

  /// 預警天數
  late int _warningDays;

  /// 照片路徑（可能是原有的或新拍的）
  String? _imagePath;

  /// 實際使用的 InputHandler
  late InputHandler _inputHandler;

  /// 實際使用的 ImageProcessor
  late ImageProcessor _imageProcessor;

  /// 權限處理器
  final AppPermissionHandler _permissionHandler = AppPermissionHandler();

  @override
  void initState() {
    super.initState();
    // 初始化控制器和狀態，使用原有食品資料
    _nameController = TextEditingController(text: widget.food.name);
    _selectedExpiryDate = widget.food.expiryDate;
    _warningDays = widget.food.warningDays;
    _warningDaysController = TextEditingController(text: _warningDays.toString());
    _imagePath = widget.food.imagePath;

    // 初始化 ImageProcessor
    _imageProcessor = widget.imageProcessor ?? ImageProcessorImpl();

    // 初始化 InputHandler
    _inputHandler = widget.inputHandler ?? InputHandlerImpl(
      imageProcessor: _imageProcessor,
    );

    // 載入分類資料
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  /// 載入分類資料並設定當前分類
  Future<void> _loadCategories() async {
    final categoryProvider = context.read<CategoryProvider>();
    await categoryProvider.loadAll();
    
    // 找到對應的分類
    if (categoryProvider.categories.isNotEmpty && mounted) {
      final matchedCategory = categoryProvider.categories.firstWhere(
        (c) => c.name == widget.food.categoryName,
        orElse: () => categoryProvider.categories.firstWhere(
          (c) => c.name == '其他',
          orElse: () => categoryProvider.categories.first,
        ),
      );
      setState(() {
        _selectedCategory = matchedCategory;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _warningDaysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('編輯食品'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // 儲存按鈕
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check),
            tooltip: '儲存',
            onPressed: _isSaving ? null : _saveFood,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 錯誤訊息顯示
            if (_errorMessage != null) _buildErrorMessage(),

            // 照片區塊
            _buildPhotoSection(),
            const SizedBox(height: 24),

            // 食品名稱輸入區塊
            _buildFoodNameSection(),
            const SizedBox(height: 24),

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

  /// 建立食品名稱輸入區塊
  ///
  /// Validates: Requirement 4.3 - 允許修改食品名稱
  Widget _buildFoodNameSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '食品名稱',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            hintText: '請輸入食品名稱',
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

  /// 建立照片區塊
  ///
  /// 顯示現有照片或提供拍照按鈕
  Widget _buildPhotoSection() {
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
        if (_imagePath != null && _imagePath!.isNotEmpty)
          _buildExistingPhoto()
        else
          _buildAddPhotoButton(),
      ],
    );
  }

  /// 建立現有照片顯示
  Widget _buildExistingPhoto() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              minHeight: 150,
              maxHeight: 250,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.file(
              File(_imagePath!),
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: double.infinity,
                  height: 150,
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
              onTap: _isCapturing ? null : _handleCameraCapture,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _isCapturing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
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
    );
  }

  /// 建立新增照片按鈕
  Widget _buildAddPhotoButton() {
    return InkWell(
      onTap: _isCapturing ? null : _handleCameraCapture,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: 120,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1,
            style: BorderStyle.solid,
          ),
        ),
        child: _isCapturing
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo,
                    size: 40,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '點擊拍照',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// 處理拍照
  Future<void> _handleCameraCapture() async {
    setState(() {
      _isCapturing = true;
      _errorMessage = null;
      _currentError = null;
    });

    try {
      // 先檢查並請求相機權限
      final permissionResult = await _permissionHandler.requestPermission(
        AppPermission.camera,
        context: context,
        showRationale: true,
      );

      if (!permissionResult.isGranted) {
        final appError = AppError.fromType(AppErrorType.cameraPermissionDenied);
        setState(() {
          _errorMessage = appError.message;
          _currentError = appError;
          _isCapturing = false;
        });
        return;
      }

      final imagePath = await _inputHandler.captureImage();
      if (imagePath != null) {
        setState(() {
          _imagePath = imagePath;
        });
      }
    } on CameraException catch (e) {
      final appError = e.toAppError();
      setState(() {
        _errorMessage = appError.message;
        _currentError = appError;
      });
    } catch (e) {
      final appError = AppError.fromType(AppErrorType.cameraCaptureFailed, originalError: e);
      setState(() {
        _errorMessage = appError.message;
        _currentError = appError;
      });
    } finally {
      setState(() {
        _isCapturing = false;
      });
    }
  }

  /// 建立分類選擇區塊
  ///
  /// 允許用戶變更食品分類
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
                }
              },
            ),
          ],
        );
      },
    );
  }

  /// 建立保存期限選擇區塊
  ///
  /// Validates: Requirement 4.3 - 允許修改保存期限
  Widget _buildExpiryDateSection() {
    final dateText =
        '${_selectedExpiryDate.year}/${_selectedExpiryDate.month.toString().padLeft(2, '0')}/${_selectedExpiryDate.day.toString().padLeft(2, '0')}';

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
                Text(dateText),
                Icon(
                  Icons.arrow_drop_down,
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _getDaysUntilExpiryText(),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade600,
              ),
        ),
      ],
    );
  }

  /// 取得距離保存期限的天數文字
  String _getDaysUntilExpiryText() {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final expiryOnly = DateTime(
      _selectedExpiryDate.year,
      _selectedExpiryDate.month,
      _selectedExpiryDate.day,
    );
    final days = expiryOnly.difference(todayOnly).inDays;
    if (days < 0) return '已過期 ${-days} 天';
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
      initialDate: _selectedExpiryDate.isBefore(todayOnly)
          ? todayOnly
          : _selectedExpiryDate,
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
  /// Validates: Requirement 4.3 - 允許修改預警天數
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

  /// 建立錯誤訊息顯示
  ///
  /// 使用統一的 ErrorDisplay Widget 顯示錯誤訊息。
  ///
  /// Validates: 錯誤處理
  Widget _buildErrorMessage() {
    if (_currentError != null) {
      return ErrorDisplay.fromAppError(
        error: _currentError!,
        onRetry: _currentError!.isRetryable ? _saveFood : null,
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

  /// 建立儲存按鈕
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
              '儲存變更',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }

  /// 驗證表單是否有效
  bool _validateForm() {
    // 食品名稱不可為空
    if (_nameController.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  /// 儲存食品變更
  ///
  /// 更新 FoodItem 並儲存到資料庫，然後導航回詳情頁面
  /// 提供詳細的錯誤訊息和重試選項
  ///
  /// Validates: Requirement 4.3, 錯誤處理
  Future<void> _saveFood() async {
    if (!_validateForm()) {
      setState(() {
        _errorMessage = '請填寫食品名稱';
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
      // 使用 copyWith 建立更新後的 FoodItem
      final updatedFood = widget.food.copyWith(
        name: _nameController.text.trim(),
        imagePath: _imagePath,
        expiryDate: _selectedExpiryDate,
        warningDays: _warningDays,
        categoryName: _selectedCategory?.name ?? widget.food.categoryName,
      );

      // 更新到資料庫
      await widget.foodRepository.updateFood(updatedFood);

      // 導航回詳情頁面，返回更新後的食品資料
      if (mounted) {
        Navigator.of(context).pop(updatedFood);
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
