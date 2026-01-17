// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// 生成 APP 圖示
/// 
/// 執行方式: dart run tool/generate_icon.dart
void main() async {
  print('開始生成 APP 圖示...');
  
  // 建立 1024x1024 的圖示
  final image = img.Image(width: 1024, height: 1024);
  
  // 背景色 - 淺綠色
  final bgColor = img.ColorRgba8(232, 245, 233, 255); // #E8F5E9
  img.fill(image, color: bgColor);
  
  // 繪製圓角背景
  _drawRoundedRect(image, 0, 0, 1024, 1024, 200, bgColor);
  
  // 冰箱主體 - 白色
  final fridgeColor = img.ColorRgba8(255, 255, 255, 255);
  final fridgeBorderColor = img.ColorRgba8(144, 202, 249, 255); // #90CAF9
  _drawRoundedRect(image, 240, 120, 400, 784, 40, fridgeColor);
  _drawRoundedRectBorder(image, 240, 120, 400, 784, 40, fridgeBorderColor, 16);
  
  // 冰箱門分隔線
  _drawLine(image, 240, 400, 640, 400, fridgeBorderColor, 8);
  
  // 冰箱把手 - 上層
  final handleColor = img.ColorRgba8(100, 181, 246, 255); // #64B5F6
  _drawRoundedRect(image, 580, 240, 24, 100, 12, handleColor);
  
  // 冰箱把手 - 下層
  _drawRoundedRect(image, 580, 520, 24, 160, 12, handleColor);
  
  // 微開的門效果
  final doorShadowColor = img.ColorRgba8(179, 229, 252, 153); // #B3E5FC with opacity
  _fillPolygon(image, [
    [640, 120], [720, 160], [720, 864], [640, 904]
  ], doorShadowColor);
  
  // 紅蘋果
  final appleColor = img.ColorRgba8(239, 83, 80, 255); // #EF5350
  _drawFilledCircle(image, 740, 300, 70, appleColor);
  // 蘋果梗
  final stemColor = img.ColorRgba8(141, 110, 99, 255); // #8D6E63
  _drawFilledEllipse(image, 740, 240, 16, 24, stemColor);
  // 蘋果葉
  final leafColor = img.ColorRgba8(76, 175, 80, 255); // #4CAF50
  _drawFilledEllipse(image, 760, 235, 20, 10, leafColor);
  
  // 橘子
  final orangeColor = img.ColorRgba8(255, 152, 0, 255); // #FF9800
  _drawFilledCircle(image, 780, 480, 60, orangeColor);
  _drawFilledCircle(image, 780, 430, 12, leafColor);
  
  // 綠色蔬菜
  final vegColor1 = img.ColorRgba8(102, 187, 106, 255); // #66BB6A
  final vegColor2 = img.ColorRgba8(129, 199, 132, 255); // #81C784
  final vegColor3 = img.ColorRgba8(165, 214, 167, 255); // #A5D6A7
  _drawFilledEllipse(image, 760, 680, 50, 80, vegColor1);
  _drawFilledEllipse(image, 730, 660, 40, 70, vegColor2);
  _drawFilledEllipse(image, 790, 670, 36, 64, vegColor3);
  
  // 牛奶盒
  final milkColor = img.ColorRgba8(255, 255, 255, 255);
  final milkBorderColor = img.ColorRgba8(66, 165, 245, 255); // #42A5F5
  _drawRoundedRect(image, 680, 760, 70, 120, 6, milkColor);
  _drawRoundedRectBorder(image, 680, 760, 70, 120, 6, milkBorderColor, 4);
  _drawRoundedRect(image, 690, 790, 50, 40, 0, milkBorderColor);
  
  // 冰箱內部雞蛋
  final eggColor = img.ColorRgba8(255, 248, 225, 255); // #FFF8E1
  final eggBorderColor = img.ColorRgba8(255, 224, 130, 255); // #FFE082
  _drawFilledEllipse(image, 360, 260, 30, 40, eggColor);
  _drawEllipseBorder(image, 360, 260, 30, 40, eggBorderColor, 4);
  _drawFilledEllipse(image, 420, 270, 30, 40, eggColor);
  _drawEllipseBorder(image, 420, 270, 30, 40, eggBorderColor, 4);
  _drawFilledEllipse(image, 480, 260, 30, 40, eggColor);
  _drawEllipseBorder(image, 480, 260, 30, 40, eggBorderColor, 4);
  
  // 儲存主圖示
  final pngBytes = img.encodePng(image);
  await File('assets/app_icon.png').writeAsBytes(pngBytes);
  print('已生成 assets/app_icon.png');
  
  // 生成前景圖（用於 Android adaptive icon）
  final foreground = img.Image(width: 1024, height: 1024);
  img.fill(foreground, color: img.ColorRgba8(0, 0, 0, 0)); // 透明背景
  
  // 複製主要內容到前景（不含背景）
  img.compositeImage(foreground, image, dstX: 0, dstY: 0);
  
  final foregroundBytes = img.encodePng(foreground);
  await File('assets/app_icon_foreground.png').writeAsBytes(foregroundBytes);
  print('已生成 assets/app_icon_foreground.png');
  
  print('圖示生成完成！');
  print('');
  print('接下來請執行以下命令生成各平台圖示：');
  print('  flutter pub get');
  print('  dart run flutter_launcher_icons');
}

void _drawRoundedRect(img.Image image, int x, int y, int width, int height, int radius, img.Color color) {
  for (int py = y; py < y + height; py++) {
    for (int px = x; px < x + width; px++) {
      if (_isInsideRoundedRect(px, py, x, y, width, height, radius)) {
        image.setPixel(px, py, color);
      }
    }
  }
}

void _drawRoundedRectBorder(img.Image image, int x, int y, int width, int height, int radius, img.Color color, int thickness) {
  for (int py = y; py < y + height; py++) {
    for (int px = x; px < x + width; px++) {
      if (_isInsideRoundedRect(px, py, x, y, width, height, radius) &&
          !_isInsideRoundedRect(px, py, x + thickness, y + thickness, width - thickness * 2, height - thickness * 2, radius - thickness)) {
        image.setPixel(px, py, color);
      }
    }
  }
}

bool _isInsideRoundedRect(int px, int py, int x, int y, int width, int height, int radius) {
  if (px < x || px >= x + width || py < y || py >= y + height) return false;
  
  // 檢查四個角
  if (px < x + radius && py < y + radius) {
    return _distance(px, py, x + radius, y + radius) <= radius;
  }
  if (px >= x + width - radius && py < y + radius) {
    return _distance(px, py, x + width - radius, y + radius) <= radius;
  }
  if (px < x + radius && py >= y + height - radius) {
    return _distance(px, py, x + radius, y + height - radius) <= radius;
  }
  if (px >= x + width - radius && py >= y + height - radius) {
    return _distance(px, py, x + width - radius, y + height - radius) <= radius;
  }
  
  return true;
}

double _distance(int x1, int y1, int x2, int y2) {
  return ((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2)).toDouble();
}

void _drawLine(img.Image image, int x1, int y1, int x2, int y2, img.Color color, int thickness) {
  for (int t = -thickness ~/ 2; t <= thickness ~/ 2; t++) {
    img.drawLine(image, x1: x1, y1: y1 + t, x2: x2, y2: y2 + t, color: color);
  }
}

void _drawFilledCircle(img.Image image, int cx, int cy, int radius, img.Color color) {
  for (int py = cy - radius; py <= cy + radius; py++) {
    for (int px = cx - radius; px <= cx + radius; px++) {
      if ((px - cx) * (px - cx) + (py - cy) * (py - cy) <= radius * radius) {
        if (px >= 0 && px < image.width && py >= 0 && py < image.height) {
          image.setPixel(px, py, color);
        }
      }
    }
  }
}

void _drawFilledEllipse(img.Image image, int cx, int cy, int rx, int ry, img.Color color) {
  for (int py = cy - ry; py <= cy + ry; py++) {
    for (int px = cx - rx; px <= cx + rx; px++) {
      final dx = (px - cx) / rx;
      final dy = (py - cy) / ry;
      if (dx * dx + dy * dy <= 1) {
        if (px >= 0 && px < image.width && py >= 0 && py < image.height) {
          image.setPixel(px, py, color);
        }
      }
    }
  }
}

void _drawEllipseBorder(img.Image image, int cx, int cy, int rx, int ry, img.Color color, int thickness) {
  for (int py = cy - ry - thickness; py <= cy + ry + thickness; py++) {
    for (int px = cx - rx - thickness; px <= cx + rx + thickness; px++) {
      final dx = (px - cx) / rx;
      final dy = (py - cy) / ry;
      final dxInner = (px - cx) / (rx - thickness);
      final dyInner = (py - cy) / (ry - thickness);
      if (dx * dx + dy * dy <= 1 && dxInner * dxInner + dyInner * dyInner > 1) {
        if (px >= 0 && px < image.width && py >= 0 && py < image.height) {
          image.setPixel(px, py, color);
        }
      }
    }
  }
}

void _fillPolygon(img.Image image, List<List<int>> points, img.Color color) {
  // 簡單的多邊形填充
  int minY = points.map((p) => p[1]).reduce((a, b) => a < b ? a : b);
  int maxY = points.map((p) => p[1]).reduce((a, b) => a > b ? a : b);
  
  for (int y = minY; y <= maxY; y++) {
    List<int> intersections = [];
    for (int i = 0; i < points.length; i++) {
      int j = (i + 1) % points.length;
      int y1 = points[i][1];
      int y2 = points[j][1];
      if ((y1 <= y && y2 > y) || (y2 <= y && y1 > y)) {
        int x1 = points[i][0];
        int x2 = points[j][0];
        int x = x1 + (y - y1) * (x2 - x1) ~/ (y2 - y1);
        intersections.add(x);
      }
    }
    intersections.sort();
    for (int i = 0; i < intersections.length - 1; i += 2) {
      for (int x = intersections[i]; x <= intersections[i + 1]; x++) {
        if (x >= 0 && x < image.width && y >= 0 && y < image.height) {
          image.setPixel(x, y, color);
        }
      }
    }
  }
}
