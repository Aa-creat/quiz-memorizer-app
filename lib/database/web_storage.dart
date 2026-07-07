import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

class WebStorage {
  WebStorage._();

  static final WebStorage instance = WebStorage._();

  Completer<web.IDBDatabase>? _dbCompleter;
  Future<void>? _initFuture;
  static const String _dbName = 'local_study_cards';
  static const String _storeName = 'store';
  static const int _version = 1;

  Future<web.IDBDatabase> get db async {
    await init();
    return _dbCompleter!.future;
  }

  Future<void> init() async {
    if (_dbCompleter?.isCompleted == true) {
      return;
    }
    if (_initFuture != null) {
      return _initFuture!;
    }

    _dbCompleter = Completer<web.IDBDatabase>();
    final openRequest = web.window.indexedDB.open(_dbName, _version);
    final completer = Completer<void>();
    _initFuture = completer.future;

    openRequest.onupgradeneeded = (web.Event event) {
      final db =
          (event.target as web.IDBOpenDBRequest).result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_storeName)) {
        db.createObjectStore(_storeName);
      }
    }.toJS;

    openRequest.onsuccess = (web.Event event) {
      final database =
          (event.target as web.IDBOpenDBRequest).result as web.IDBDatabase;
      if (!(_dbCompleter?.isCompleted ?? true)) {
        _dbCompleter?.complete(database);
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    }.toJS;

    openRequest.onerror = (web.Event event) {
      final err = (event.target as web.IDBOpenDBRequest).error;
      if (!(_dbCompleter?.isCompleted ?? true)) {
        _dbCompleter?.completeError(err ?? 'Failed to open IndexedDB');
      }
      _dbCompleter = null;
      if (!completer.isCompleted) {
        completer.completeError(err ?? 'Failed to open IndexedDB');
      }
    }.toJS;

    return completer.future.whenComplete(() {
      _initFuture = null;
    });
  }

  Future<void> setItem(String key, String value) async {
    final database = await db;
    await _runTransaction(database, (store) {
      store.put(value.toJS, key.toJS);
    });
  }

  Future<String?> getItem(String key) async {
    final database = await db;
    final result = await _getRaw(database, key);
    if (result == null || result.isNull) return null;
    return result.dartify() as String?;
  }

  Future<void> removeItem(String key) async {
    final database = await db;
    await _runTransaction(database, (store) {
      store.delete(key.toJS);
    });
  }

  Future<void> setBinary(String key, Uint8List value) async {
    final database = await db;
    final jsArray = value.toJS;
    await _runTransaction(database, (store) {
      store.put(jsArray, key.toJS);
    });
  }

  Future<Uint8List?> getBinary(String key) async {
    final database = await db;
    final result = await _getRaw(database, key);
    if (result == null || result.isNull) return null;
    return (result as JSUint8Array).toDart;
  }

  Future<void> setJson(String key, Object value) async {
    await setItem(key, jsonEncode(value));
  }

  Future<T?> getJson<T>(String key) async {
    final raw = await getItem(key);
    if (raw == null) return null;
    return jsonDecode(raw) as T;
  }

  Future<void> _runTransaction(
    web.IDBDatabase database,
    void Function(web.IDBObjectStore store) operation,
  ) async {
    final completer = Completer<void>();
    final transaction = database.transaction(_storeName.toJS, 'readwrite'.toJS as web.IDBTransactionMode);
    final store = transaction.objectStore(_storeName);
    try {
      operation(store);
      transaction.oncomplete = (web.Event _) {
        if (!completer.isCompleted) completer.complete();
      }.toJS;
      transaction.onerror = (web.Event event) {
        if (!completer.isCompleted) {
          completer.completeError(
            (event.target as web.IDBRequest).error ?? 'Transaction error',
          );
        }
      }.toJS;
    } catch (e) {
      if (!completer.isCompleted) completer.completeError(e);
    }
    return completer.future;
  }

  Future<JSAny?> _getRaw(web.IDBDatabase database, String key) async {
    final completer = Completer<JSAny?>();
    final transaction = database.transaction(_storeName.toJS, 'readonly'.toJS as web.IDBTransactionMode);
    final store = transaction.objectStore(_storeName);
    final request = store.get(key.toJS);
    request.onsuccess = (web.Event event) {
      completer.complete(request.result);
    }.toJS;
    request.onerror = (web.Event event) {
      completer.completeError(request.error ?? 'Get error');
    }.toJS;
    return completer.future;
  }
}

