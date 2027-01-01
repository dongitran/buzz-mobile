// The app's SQLite calls, served in the browser by SQLite compiled to wasm.
import 'package:sqlite3/common.dart';
import 'package:sqlite3/wasm.dart';

export 'package:sqlite3/common.dart';

typedef Database = CommonDatabase;
typedef PreparedStatement = CommonPreparedStatement;

late final WasmSqlite3 sqlite3;

Future<void> loadWebSqlite() async {
  final loaded = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
  loaded.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
  sqlite3 = loaded;
}
