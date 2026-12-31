import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const _canvasSize = 1024;
const _background = [23, 107, 80, 255];
const _white = [255, 255, 255, 255];
const _mint = [184, 233, 134, 255];

void main() {
  const outputs = <String, int>{
    'android/app/src/main/res/mipmap-mdpi/ic_launcher.png': 48,
    'android/app/src/main/res/mipmap-hdpi/ic_launcher.png': 72,
    'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png': 96,
    'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png': 144,
    'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png': 192,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png': 20,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png': 40,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png': 60,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png': 29,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png': 58,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png': 87,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png': 40,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png': 80,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png': 120,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png': 120,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png': 180,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png': 76,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png': 152,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png':
        167,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png':
        1024,
  };

  final basePath = Directory.current.path;
  final source = _drawIcon();
  for (final entry in outputs.entries) {
    final path = entry.key.split('/').join(Platform.pathSeparator);
    File('$basePath${Platform.pathSeparator}$path')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(
        _encodePng(_renderIcon(source, entry.value), entry.value),
      );
  }
}

Uint8List _drawIcon() {
  final source = Uint8List(_canvasSize * _canvasSize * 4);
  _fillRect(source, 0, 0, _canvasSize, _canvasSize, _background);

  _fillRoundedRect(source, 145, 320, 290, 704, 46, _white);
  _fillRoundedRect(source, 734, 320, 879, 704, 46, _white);
  _fillRoundedRect(source, 290, 390, 382, 634, 30, _white);
  _fillRoundedRect(source, 642, 390, 734, 634, 30, _white);
  _fillRoundedRect(source, 350, 462, 674, 562, 42, _white);
  _fillRoundedRect(source, 474, 462, 550, 562, 28, _mint);
  return source;
}

Uint8List _renderIcon(Uint8List source, int size) {
  final pixels = Uint8List(size * size * 4);
  for (var y = 0; y < size; y++) {
    final top = y * _canvasSize ~/ size;
    final bottom = (y + 1) * _canvasSize ~/ size;
    for (var x = 0; x < size; x++) {
      final left = x * _canvasSize ~/ size;
      final right = (x + 1) * _canvasSize ~/ size;
      final sampleCount = (bottom - top) * (right - left);
      final destination = (y * size + x) * 4;
      for (var channel = 0; channel < 4; channel++) {
        var total = 0;
        for (var sourceY = top; sourceY < bottom; sourceY++) {
          for (var sourceX = left; sourceX < right; sourceX++) {
            total += source[(sourceY * _canvasSize + sourceX) * 4 + channel];
          }
        }
        pixels[destination + channel] = total ~/ sampleCount;
      }
    }
  }
  return pixels;
}

void _fillRect(
  Uint8List pixels,
  int left,
  int top,
  int right,
  int bottom,
  List<int> color,
) {
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      final index = (y * _canvasSize + x) * 4;
      for (var channel = 0; channel < 4; channel++) {
        pixels[index + channel] = color[channel];
      }
    }
  }
}

void _fillRoundedRect(
  Uint8List pixels,
  int left,
  int top,
  int right,
  int bottom,
  int radius,
  List<int> color,
) {
  final radiusSquared = radius * radius;
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      final centerX = x < left + radius
          ? left + radius
          : x >= right - radius
          ? right - radius - 1
          : x;
      final centerY = y < top + radius
          ? top + radius
          : y >= bottom - radius
          ? bottom - radius - 1
          : y;
      final deltaX = x - centerX;
      final deltaY = y - centerY;
      if (deltaX * deltaX + deltaY * deltaY > radiusSquared) continue;
      final index = (y * _canvasSize + x) * 4;
      for (var channel = 0; channel < 4; channel++) {
        pixels[index + channel] = color[channel];
      }
    }
  }
}

Uint8List _encodePng(Uint8List pixels, int size) {
  final rowLength = size * 4;
  final scanlines = Uint8List((rowLength + 1) * size);
  for (var row = 0; row < size; row++) {
    final destination = row * (rowLength + 1);
    scanlines[destination] = 0;
    scanlines.setRange(
      destination + 1,
      destination + rowLength + 1,
      pixels.skip(row * rowLength).take(rowLength),
    );
  }

  final header = ByteData(13)
    ..setUint32(0, size, Endian.big)
    ..setUint32(4, size, Endian.big)
    ..setUint8(8, 8)
    ..setUint8(9, 6);
  final bytes = BytesBuilder()
    ..add([137, 80, 78, 71, 13, 10, 26, 10])
    ..add(_pngChunk('IHDR', header.buffer.asUint8List()))
    ..add(_pngChunk('IDAT', ZLibCodec(level: 9).encode(scanlines)))
    ..add(_pngChunk('IEND', const []));
  return bytes.toBytes();
}

List<int> _pngChunk(String type, List<int> data) {
  final typeBytes = utf8.encode(type);
  final checksumData = [...typeBytes, ...data];
  final length = ByteData(4)..setUint32(0, data.length, Endian.big);
  final checksum = ByteData(4)..setUint32(0, _crc32(checksumData), Endian.big);
  return [
    ...length.buffer.asUint8List(),
    ...checksumData,
    ...checksum.buffer.asUint8List(),
  ];
}

int _crc32(List<int> bytes) {
  var checksum = 0xffffffff;
  for (final byte in bytes) {
    checksum ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      checksum = (checksum & 1) == 1
          ? (checksum >> 1) ^ 0xedb88320
          : checksum >> 1;
    }
  }
  return (checksum ^ 0xffffffff) & 0xffffffff;
}
