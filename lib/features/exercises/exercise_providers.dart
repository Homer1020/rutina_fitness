import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'data/exercise_catalog_cache.dart';
import 'data/exercise_image_cache.dart';
import 'data/exercise_image_repository.dart';
import 'data/exercise_repository.dart';

final exerciseRepositoryProvider = Provider<ExerciseRepository>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ExerciseRepository(
    client: client,
    cache: SharedPreferencesExerciseCatalogCache(),
  );
});

final exerciseCatalogProvider = FutureProvider<ExerciseCatalogResult>((ref) {
  return ref.watch(exerciseRepositoryProvider).loadCatalog();
});

final exerciseDetailsProvider =
    FutureProvider.family<ExerciseDetailsResult, String>((ref, exerciseId) {
      return ref.watch(exerciseRepositoryProvider).loadDetails(exerciseId);
    });

final exerciseImageRepositoryProvider = Provider<ExerciseImageRepository>((
  ref,
) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ExerciseImageRepository(
    client: client,
    cache: SharedPreferencesExerciseImageCache(),
  );
});

final exerciseImageProvider = FutureProvider.family<Uint8List, String>((
  ref,
  url,
) {
  return ref.watch(exerciseImageRepositoryProvider).load(url);
});
