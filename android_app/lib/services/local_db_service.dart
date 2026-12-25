// Selects the LocalDbService implementation at compile time:
// sqflite where dart:io exists (mobile), SharedPreferences on the web.
export 'db_web.dart' if (dart.library.io) 'db_mobile.dart';
