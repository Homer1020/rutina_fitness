import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/exercise_catalog.dart';
import '../domain/exercise_details.dart';
import '../domain/exercise_vocabulary.dart';
import 'exercise_catalog_cache.dart';

class ExerciseRepository {
  ExerciseRepository({required this.client, required this.cache});

  static const sourceCommit = '2e71b32c9f78c1c9302772638204fbfafae1e86c';
  static const sourceVersion = '1.2.0';
  static const rawBaseUrl =
      'https://raw.githubusercontent.com/yupipi93/open-exercises-3d/$sourceCommit/';
  static const imageBaseUrl =
      'https://cdn.jsdelivr.net/gh/yupipi93/open-exercises-3d@$sourceCommit/';

  static final _idPattern = RegExp(r'^[a-zA-Z0-9_-]+$');
  static const _requestTimeout = Duration(seconds: 15);

  final http.Client client;
  final ExerciseCatalogCache cache;

  Uri get catalogUri => Uri.parse('${rawBaseUrl}data/lang/es.json');

  Uri get vocabularyUri => Uri.parse('${rawBaseUrl}data/vocabulary.json');

  Uri detailsUri(String exerciseId) {
    if (!_idPattern.hasMatch(exerciseId)) {
      throw const ExerciseRepositoryException(
        'Identificador de ejercicio no válido.',
      );
    }
    return Uri.parse('${rawBaseUrl}data/exercises/$exerciseId.json');
  }

  static String? imageUrlFor(String? path) {
    if (path == null ||
        !path.startsWith('images/') ||
        path.startsWith('/') ||
        path.split('/').contains('..')) {
      return null;
    }
    return '$imageBaseUrl$path';
  }

  Future<ExerciseCatalogResult> loadCatalog() async {
    ExerciseCatalog? catalog;
    var fromCache = false;
    final cachedCatalog = await cache.readCatalog();
    if (cachedCatalog != null) {
      try {
        final parsed = ExerciseCatalog.fromJson(jsonDecode(cachedCatalog));
        if (parsed.version == sourceVersion) {
          catalog = parsed;
          fromCache = true;
        } else {
          await cache.clearCatalog();
        }
      } on FormatException {
        await cache.clearCatalog();
      }
    }

    if (catalog == null) {
      final json = await _download(catalogUri);
      try {
        catalog = ExerciseCatalog.fromJson(jsonDecode(json));
      } on FormatException {
        throw const ExerciseRepositoryException(
          'El catálogo descargado no se pudo interpretar.',
        );
      }
      if (catalog.version != sourceVersion) {
        throw const ExerciseRepositoryException(
          'La versión del catálogo recibida no coincide con la versión fijada.',
        );
      }
      await cache.writeCatalog(json);
    }

    final vocabulary = await _loadVocabulary();
    return ExerciseCatalogResult(
      catalog: catalog,
      vocabulary: vocabulary,
      isFromCache: fromCache,
    );
  }

  Future<ExerciseDetailsResult> loadDetails(String exerciseId) async {
    final uri = detailsUri(exerciseId);
    final cached = await cache.readDetails(exerciseId);
    if (cached != null) {
      try {
        final details = _decodeDetails(cached);
        if (details.id == exerciseId) {
          return ExerciseDetailsResult(details: details, isFromCache: true);
        }
      } on FormatException {
        // Descarga una ficha válida si la entrada guardada está incompleta.
      }
    }

    final json = await _download(uri);
    late final ExerciseDetails details;
    try {
      details = _decodeDetails(json);
    } on FormatException {
      throw const ExerciseRepositoryException(
        'La ficha descargada no se pudo interpretar.',
      );
    }
    if (details.id != exerciseId) {
      throw const ExerciseRepositoryException(
        'La ficha recibida no corresponde al ejercicio solicitado.',
      );
    }
    await cache.writeDetails(exerciseId, json);
    return ExerciseDetailsResult(details: details, isFromCache: false);
  }

  Future<ExerciseVocabulary> _loadVocabulary() async {
    final cached = await cache.readVocabulary();
    if (cached != null) {
      try {
        return ExerciseVocabulary.fromJson(jsonDecode(cached));
      } on FormatException {
        // Reintenta con la copia fijada si el valor local no se puede leer.
      }
    }
    try {
      final json = await _download(vocabularyUri);
      await cache.writeVocabulary(json);
      return ExerciseVocabulary.fromJson(jsonDecode(json));
    } on Object {
      return const ExerciseVocabulary();
    }
  }

  ExerciseDetails _decodeDetails(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map) {
      throw const FormatException('La ficha no es un objeto JSON.');
    }
    return ExerciseDetails.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<String> _download(Uri uri) async {
    try {
      final response = await client.get(uri).timeout(_requestTimeout);
      if (response.statusCode != 200) {
        throw const ExerciseRepositoryException(
          'La fuente de ejercicios no está disponible en este momento.',
        );
      }
      return response.body;
    } on ExerciseRepositoryException {
      rethrow;
    } on Object {
      throw const ExerciseRepositoryException(
        'No se pudo conectar con el catálogo. Comprueba tu conexión e inténtalo de nuevo.',
      );
    }
  }
}

class ExerciseCatalogResult {
  const ExerciseCatalogResult({
    required this.catalog,
    required this.vocabulary,
    required this.isFromCache,
  });

  final ExerciseCatalog catalog;
  final ExerciseVocabulary vocabulary;
  final bool isFromCache;
}

class ExerciseDetailsResult {
  const ExerciseDetailsResult({
    required this.details,
    required this.isFromCache,
  });

  final ExerciseDetails details;
  final bool isFromCache;
}

class ExerciseRepositoryException implements Exception {
  const ExerciseRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
