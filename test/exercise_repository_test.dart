import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_catalog_cache.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_image_cache.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_image_repository.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_repository.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_catalog.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_details.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_search.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_vocabulary.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late String catalogJson;
  late String detailJson;
  late String vocabularyJson;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    catalogJson = await File('test/fixtures/open_exercises_sample_es.json')
        .readAsString();
    detailJson = await File('test/fixtures/open_exercise_detail_sample.json')
        .readAsString();
    vocabularyJson = await File(
      'test/fixtures/open_exercises_vocabulary_sample.json',
    ).readAsString();
  });

  test('parses Spanish summaries and ignores incomplete catalog entries', () {
    final catalog = ExerciseCatalog.fromJson(jsonDecode(catalogJson));

    expect(catalog.version, ExerciseRepository.sourceVersion);
    expect(catalog.exercises, hasLength(2));
    expect(catalog.exercises.first.name, contains('cuello'));
    expect(catalog.exercises.first.steps, hasLength(4));
    expect(catalog.exercises.last.description, isNull);
    expect(catalog.exercises.last.steps, isEmpty);
  });

  test('parses detail metadata and translates muscles and equipment', () {
    final details = ExerciseDetails.fromJson(
      Map<String, dynamic>.from(jsonDecode(detailJson) as Map),
    );
    final vocabulary = ExerciseVocabulary.fromJson(jsonDecode(vocabularyJson));

    expect(details.primaryMuscles, ['traps']);
    expect(details.secondaryMuscles, ['lower_back']);
    expect(details.equipment, ['bodyweight']);
    expect(vocabulary.muscleLabel('traps'), 'Trapecios');
    expect(vocabulary.muscleLabel('lower_back'), 'Zona lumbar');
    expect(vocabulary.equipmentLabel(details.equipment.first), 'Peso corporal');
    expect(details.imagePaths['card'], 'images/everkinetic-33/card.webp');
    expect(details.originAuthor, 'Everkinetic (Greg Priday)');
    expect(details.originLicense, 'CC-BY-SA-4.0');
    expect(details.translationAuthor, 'open-exercises-3d (AI-assisted)');
  });

  test('constructs pinned safe image URLs and rejects unsafe paths', () {
    final url = ExerciseRepository.imageUrlFor(
      'images/everkinetic-33/card.webp',
    );

    expect(url, contains('@${ExerciseRepository.sourceCommit}/images/'));
    expect(ExerciseRepository.imageUrlFor('../secret.webp'), isNull);
    expect(
      ExerciseRepository.imageUrlFor('https://example.com/image.webp'),
      isNull,
    );
    expect(ExerciseRepository.imageUrlFor(null), isNull);
  });

  test(
    'caches the catalog, vocabulary, and viewed details for offline use',
    () async {
      final cache = SharedPreferencesExerciseCatalogCache();
      final requestPaths = <String>[];
      final client = MockClient((request) async {
        requestPaths.add(request.url.path);
        if (request.url.path.endsWith('/data/lang/es.json')) {
          return http.Response(catalogJson, 200);
        }
        if (request.url.path.endsWith('/data/vocabulary.json')) {
          return http.Response(vocabularyJson, 200);
        }
        if (request.url.path.endsWith('/data/exercises/everkinetic-33.json')) {
          return http.Response(detailJson, 200);
        }
        return http.Response('not found', 404);
      });
      final repository = ExerciseRepository(client: client, cache: cache);

      final onlineCatalog = await repository.loadCatalog();
      final onlineDetails = await repository.loadDetails('everkinetic-33');
      expect(onlineCatalog.isFromCache, isFalse);
      expect(onlineDetails.isFromCache, isFalse);
      expect(requestPaths, hasLength(3));

      final offlineRepository = ExerciseRepository(
        client: MockClient(
          (request) async => throw const SocketException('offline'),
        ),
        cache: cache,
      );
      final cachedCatalog = await offlineRepository.loadCatalog();
      final cachedDetails = await offlineRepository.loadDetails(
        'everkinetic-33',
      );

      expect(cachedCatalog.isFromCache, isTrue);
      expect(cachedCatalog.catalog.exercises, hasLength(2));
      expect(cachedDetails.isFromCache, isTrue);
      expect(cachedDetails.details.name, contains('cuello'));
    },
  );

  test(
    'recovers from invalid cache data and rejects unsafe or mismatched details',
    () async {
      SharedPreferences.setMockInitialValues({
        'open_exercises_es_1_2_0': '{"exercises":"malformed"}',
      });
      final cache = SharedPreferencesExerciseCatalogCache();
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/data/lang/es.json')) {
          return http.Response(catalogJson, 200);
        }
        if (request.url.path.endsWith('/data/vocabulary.json')) {
          return http.Response(vocabularyJson, 200);
        }
        return http.Response(detailJson, 200);
      });
      final repository = ExerciseRepository(client: client, cache: cache);

      final catalog = await repository.loadCatalog();
      expect(catalog.isFromCache, isFalse);
      expect(
        () => repository.detailsUri('../other'),
        throwsA(isA<ExerciseRepositoryException>()),
      );
      await expectLater(
        repository.loadDetails('wger-1'),
        throwsA(isA<ExerciseRepositoryException>()),
      );
    },
  );

  test('keeps requested images locally and caps image cache size', () async {
    final url =
        'https://cdn.jsdelivr.net/gh/example/open-exercises/images/item.webp';
    final bytes = Uint8List.fromList(List.generate(128, (index) => index));
    final cache = SharedPreferencesExerciseImageCache();
    final repository = ExerciseImageRepository(
      client: MockClient((request) async => http.Response.bytes(bytes, 200)),
      cache: cache,
    );

    expect(await repository.load(url), orderedEquals(bytes));
    final offlineRepository = ExerciseImageRepository(
      client: MockClient(
        (request) async => throw const SocketException('offline'),
      ),
      cache: cache,
    );
    expect(await offlineRepository.load(url), orderedEquals(bytes));

    final tooLarge = Uint8List(
      SharedPreferencesExerciseImageCache.maxCacheableBytes + 1,
    );
    await cache.write('$url/large', tooLarge);
    expect(await cache.read('$url/large'), isNull);
  });

  test(
    'filters by exercise name and description, ignoring surrounding whitespace',
    () {
      final catalog = ExerciseCatalog.fromJson(jsonDecode(catalogJson));
      final filtered = filterExercises(catalog.exercises, '   SENTADILLA  ');

      expect(filtered, hasLength(1));
      expect(filtered.single.id, 'wger-1');
    },
  );
}
