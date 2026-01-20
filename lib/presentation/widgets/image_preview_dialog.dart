import 'dart:io';

import 'package:flutter/material.dart';

/// 圖片預覽對話框
///
/// 點擊圖片後顯示放大預覽，支援：
/// - 置中顯示，約佔畫面 85% 寬度
/// - 雙指縮放（pinch to zoom）
/// - 拖曳平移
/// - 右上角關閉按鈕
/// - 點擊背景關閉
/// - 半透明背景濾網（支援淺色/深色模式）
class ImagePreviewDialog extends StatefulWidget {
  /// 圖片路徑
  final String imagePath;

  /// 圖片佔畫面寬度的比例（預設 0.85，可調整）
  final double widthRatio;

  /// 最大高度比例（相對於畫面高度）
  final double maxHeightRatio;

  /// 最小縮放倍數
  final double minScale;

  /// 最大縮放倍數
  final double maxScale;

  const ImagePreviewDialog({
    super.key,
    required this.imagePath,
    this.widthRatio = 0.85,
    this.maxHeightRatio = 0.7,
    this.minScale = 1.0,
    this.maxScale = 4.0,
  });

  /// 顯示圖片預覽對話框
  ///
  /// [context] BuildContext
  /// [imagePath] 圖片檔案路徑
  /// [widthRatio] 圖片佔畫面寬度的比例（預設 0.85）
  /// [maxHeightRatio] 最大高度比例（預設 0.7）
  /// [minScale] 最小縮放倍數（預設 1.0）
  /// [maxScale] 最大縮放倍數（預設 4.0）
  static Future<void> show(
    BuildContext context, {
    required String imagePath,
    double widthRatio = 0.85,
    double maxHeightRatio = 0.7,
    double minScale = 1.0,
    double maxScale = 4.0,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => ImagePreviewDialog(
        imagePath: imagePath,
        widthRatio: widthRatio,
        maxHeightRatio: maxHeightRatio,
        minScale: minScale,
        maxScale: maxScale,
      ),
    );
  }

  @override
  State<ImagePreviewDialog> createState() => _ImagePreviewDialogState();
}

class _ImagePreviewDialogState extends State<ImagePreviewDialog> {
  /// 用於控制縮放和平移
  final TransformationController _transformationController =
      TransformationController();

  /// 追蹤當前是否有縮放
  bool _isZoomed = false;

  /// 記錄雙擊位置
  Offset _doubleTapPosition = Offset.zero;

  /// 圖片容器的 GlobalKey，用於計算相對位置
  final GlobalKey _imageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformChanged);
    _transformationController.dispose();
    super.dispose();
  }

  /// 監聽縮放變化
  void _onTransformChanged() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final isZoomed = scale > 1.01; // 允許一點誤差
    if (isZoomed != _isZoomed) {
      setState(() {
        _isZoomed = isZoomed;
      });
    }
  }

  /// 重置縮放
  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  /// 雙擊切換縮放（以點擊位置為中心）
  void _handleDoubleTap() {
    if (_isZoomed) {
      _resetZoom();
    } else {
      // 取得圖片容器的位置和大小
      final RenderBox? renderBox =
          _imageKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox == null) return;

      // 將全局座標轉換為相對於圖片容器的局部座標
      final localPosition = renderBox.globalToLocal(_doubleTapPosition);
      final size = renderBox.size;

      // 計算放大倍數
      const double scale = 2.5;

      // 計算需要平移的量，使點擊位置成為放大後的中心
      // 公式：translate = position * (scale - 1)
      final double dx = localPosition.dx * (scale - 1);
      final double dy = localPosition.dy * (scale - 1);

      // 建立變換矩陣：先平移再縮放
      final matrix = Matrix4.identity()
        ..translate(-dx, -dy)
        ..scale(scale);

      _transformationController.value = matrix;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;
    final imageWidth = screenSize.width * widget.widthRatio;
    final maxImageHeight = screenSize.height * widget.maxHeightRatio;

    return GestureDetector(
      // 點擊背景關閉（只有在未縮放時才關閉）
      onTap: () {
        if (!_isZoomed) {
          Navigator.of(context).pop();
        } else {
          _resetZoom();
        }
      },
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // 半透明背景濾網
            Container(
              width: double.infinity,
              height: double.infinity,
              color: isDarkMode
                  ? Colors.black.withValues(alpha: 0.75)
                  : Colors.black.withValues(alpha: 0.7),
            ),
            // 可縮放的圖片
            Center(
              child: GestureDetector(
                // 阻止點擊圖片時關閉對話框
                onTap: () {
                  // 空操作，阻止事件冒泡
                },
                // 記錄雙擊位置
                onDoubleTapDown: (details) {
                  _doubleTapPosition = details.globalPosition;
                },
                // 雙擊切換縮放
                onDoubleTap: _handleDoubleTap,
                child: Container(
                  key: _imageKey,
                  constraints: BoxConstraints(
                    maxWidth: imageWidth,
                    maxHeight: maxImageHeight,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: InteractiveViewer(
                      transformationController: _transformationController,
                      minScale: widget.minScale,
                      maxScale: widget.maxScale,
                      // 限制在邊界內，不允許超出
                      constrained: true,
                      boundaryMargin: EdgeInsets.zero,
                      child: Image.file(
                        File(widget.imagePath),
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: imageWidth,
                            height: 200,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image,
                                  size: 48,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '無法載入照片',
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 右上角關閉按鈕
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 16,
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
            // 縮放提示（首次顯示時）
            if (!_isZoomed)
              Positioned(
                bottom: MediaQuery.of(context).padding.bottom + 32,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '雙指縮放 · 雙擊放大',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
