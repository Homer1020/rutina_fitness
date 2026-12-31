import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ExerciseCatalogCache {
  Future<String?> readCatalog();

  Future<void> writeCatalog(String json);

  Future<void> clearCatalog();

  Future<String?> readVocabulary();

  Future<void> writeVocabulary(String json);

  Future<String?> readDetails(String exerciseId);

  Future<void> writeDetails(String exerciseId, String json);
}

class SharedPreferencesExerciseCatalogCache implements ExerciseCatalogCache {
  static const _catalogKey = 'open_exercises_es_1_2_0';
  static const _vocabularyKey = 'open_exercises_vocabulary_1_2_0';
  static const _detailsPrefix = 'open_exercises_detail_1_2_0_';

  Future<SharedPreferences> get _preferences => SharedPreferences.getInstance();

  @override
  Future<String?> readCatalog() async =>
      (await _preferences).getString(_catalogKey);

  @override
  Future<void> writeCatalog(String json) async {
    await (await _preferences).setString(_catalogKey, json);
  }

  @override
  Future<void> clearCatalog() async {
    await (await _preferences).remove(_catalogKey);
  }

  @override
  Future<String?> readVocabulary() async =>
      (await _preferences).getString(_vocabularyKey);

  @override
  Future<void> writeVocabulary(String json) async {
    await (await _preferences).setString(_vocabularyKey, json);
  }

  @override
  Future<String?> readDetails(String exerciseId) async =>
      (await _preferences).getString('$_detailsPrefix$exerciseId');

  @override
  Future<void> writeDetails(String exerciseId, String json) async {
    await (await _preferences).setString('$_detailsPrefix$exerciseId', json);
  }
}
