import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'exercise_image_cache.dart';

class ExerciseImageRepository {
  ExerciseImageRepository({required this.client, required this.cache});

  final http.Client client;
  final SharedPreferencesExerciseImageCache cache;

  Future<Uint8List> load(String url) async {
    final cached = await cache.read(url);
    if (cached != null) return cached;

    final response = await client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw const ExerciseImageException(
        'La imagen no está disponible en este momento.',
      );
    }
    final bytes = response.bodyBytes;
    await cache.write(url, bytes);
    return bytes;
  }
}

class ExerciseImageException implements Exception {
  const ExerciseImageException(this.message);

  final String message;

  @override
  String toString() => message;
}
