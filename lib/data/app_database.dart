import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  Future<Database>? _opening;
  Future<Database> get database => _opening ??= _open();

  // Keep the original filename so installed apps retain their data.
  static const schemaVersion = 2;

  Future<Database> _open() async {
    try {
      return await openDatabase(
        p.join(await getDatabasesPath(), 'fintrack.db'),
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL COLLATE NOCASE CHECK(length(trim(name)) > 0),
            flow TEXT NOT NULL CHECK(flow IN ('income','expense')),
            UNIQUE(name, flow)
          )''');
          await db.execute('''CREATE TABLE entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category_id INTEGER NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
            amount INTEGER NOT NULL CHECK(typeof(amount) = 'integer' AND amount > 0),
            entry_date TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT ''
          )''');
          await db.execute('CREATE INDEX idx_entries_date ON entries(entry_date)');
          await db.execute('CREATE INDEX idx_entries_category ON entries(category_id)');
          await _installIntegrityTrigger(db);
          for (final row in [
            {'name': 'Uang saku', 'flow': 'income'},
            {'name': 'Beasiswa', 'flow': 'income'},
            {'name': 'Makanan', 'flow': 'expense'},
            {'name': 'Transportasi', 'flow': 'expense'},
            {'name': 'Kuliah', 'flow': 'expense'},
          ]) {
            await db.insert('categories', row);
          }
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2 && newVersion >= 2) {
            // Non-destructive migration: no DROP TABLE or data deletion.
            await _installIntegrityTrigger(db);
          }
        },
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  // Protect historical cash-flow classification, even for direct SQL writes.
  Future<void> _installIntegrityTrigger(Database db) async {
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS trg_category_flow_guard
      BEFORE UPDATE OF flow ON categories
      FOR EACH ROW
      WHEN NEW.flow <> OLD.flow AND EXISTS (
        SELECT 1 FROM entries WHERE category_id = OLD.id
      )
      BEGIN
        SELECT RAISE(ABORT, 'category_flow_in_use');
      END
    ''');
  }
}
