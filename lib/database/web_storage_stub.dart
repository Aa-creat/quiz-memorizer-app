import 'dart:typed_data';

class WebStorage {
  WebStorage._();

  static final WebStorage instance = WebStorage._();

  Future<void> init() async {}

  Future<void> setItem(String key, String value) async {}

  Future<String?> getItem(String key) async => null;

  Future<void> removeItem(String key) async {}

  Future<void> setBinary(String key, Uint8List value) async {}

  Future<Uint8List?> getBinary(String key) async => null;

  Future<void> setJson(String key, Object value) async {}

  Future<T?> getJson<T>(String key) async => null;
}