import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesExerciseImageCache {
  static const _keyPrefix = 'open_exercises_image_1_2_0_';
  static const _keysKey = 'open_exercises_image_keys_1_2_0';
  static const _maxCachedImages = 6;
  static const maxCacheableBytes = 350 * 1024;

  Future<Uint8List?> read(String url) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_cacheKey(url));
    if (encoded == null) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      await preferences.remove(_cacheKey(url));
      return null;
    }
  }

  Future<void> write(String url, Uint8List bytes) async {
    if (bytes.lengthInBytes > maxCacheableBytes) return;
    final preferences = await SharedPreferences.getInstance();
    final key = _cacheKey(url);
    final keys = preferences.getStringList(_keysKey) ?? [];
    keys.remove(key);
    keys.insert(0, key);
    while (keys.length > _maxCachedImages) {
      await preferences.remove(keys.removeLast());
    }
    await preferences.setString(key, base64Encode(bytes));
    await preferences.setStringList(_keysKey, keys);
  }

  String _cacheKey(String url) =>
      '$_keyPrefix${base64Url.encode(utf8.encode(url))}';
}
