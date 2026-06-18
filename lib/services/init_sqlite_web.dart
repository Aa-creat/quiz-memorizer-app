import 'package:sqlite3/wasm.dart';

import 'study_service.dart';

Future<void> initSqliteWeb(StudyService service) async {
  final sqlite3 = await WasmSqlite3.loadFromUrlString('sqlite3.wasm');
  service.setWebSqlite3(sqlite3);
}
