// Draws the app icon and writes every Android and iOS size.
// Run from the project folder:  dart run tool/generate_icon.dart
import 'dart:io';

import 'package:image/image.dart' as img;

const _blue = (0x1E, 0x88, 0xE5);

/// The icon at [size] pixels. iOS icons must be square with no transparency.
img.Image drawIcon(int size, {required bool rounded}) {
  const s = 2048; // draw large, then shrink, for smooth edges
  final c = img.Image(width: s, height: s, numChannels: 4);
  final blue = img.ColorRgba8(_blue.$1, _blue.$2, _blue.$3, 255);
  final white = img.ColorRgba8(255, 255, 255, 255);
  int px(double f) => (f * s).round();

  img.fillRect(c,
      x1: 0, y1: 0, x2: s - 1, y2: s - 1,
      color: blue, radius: rounded ? px(0.22) : 0);

  // Speech bubble with a tail at the lower left.
  img.fillRect(c,
      x1: px(0.18), y1: px(0.22), x2: px(0.82), y2: px(0.66),
      color: white, radius: px(0.12));
  img.fillPolygon(c, color: white, vertices: [
    img.Point(px(0.30), px(0.62)),
    img.Point(px(0.24), px(0.82)),
    img.Point(px(0.50), px(0.62)),
  ]);

  // Three "talking" dots.
  for (final x in [0.35, 0.50, 0.65]) {
    img.fillCircle(c, x: px(x), y: px(0.44), radius: px(0.055), color: blue);
  }
  return img.copyResize(c,
      width: size, height: size, interpolation: img.Interpolation.average);
}

void write(String path, img.Image image) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(img.encodePng(image));
}

void main() {
  const android = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  android.forEach((density, size) {
    write('android/app/src/main/res/mipmap-$density/ic_launcher.png',
        drawIcon(size, rounded: true));
  });

  const ios = {
    '20x20@1x': 20, '20x20@2x': 40, '20x20@3x': 60,
    '29x29@1x': 29, '29x29@2x': 58, '29x29@3x': 87,
    '40x40@1x': 40, '40x40@2x': 80, '40x40@3x': 120,
    '60x60@2x': 120, '60x60@3x': 180,
    '76x76@1x': 76, '76x76@2x': 152,
    '83.5x83.5@2x': 167, '1024x1024@1x': 1024,
  };
  final square = drawIcon(1024, rounded: false);
  ios.forEach((name, size) {
    final icon = img.copyResize(square,
        width: size, height: size, interpolation: img.Interpolation.average);
    write('ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-$name.png',
        icon.convert(numChannels: 3));
  });

  write('assets/icon/icon.png', drawIcon(512, rounded: true));
  stdout.writeln('Icons written.');
}
