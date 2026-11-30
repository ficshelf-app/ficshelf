import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('upgrading from v5 adds purged_fics and drops orphaned refresh states', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = Database(
      NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute('CREATE TABLE fics (id TEXT NOT NULL PRIMARY KEY)')
            ..execute('CREATE TABLE fic_refresh_states (fic_id TEXT NOT NULL PRIMARY KEY)')
            ..execute("INSERT INTO fics (id) VALUES ('kept')")
            ..execute("INSERT INTO fic_refresh_states (fic_id) VALUES ('kept'), ('orphan')")
            ..execute('PRAGMA user_version = 5');
        },
      ),
    );
    addTearDown(db.close);

    final refreshIds = await db
        .customSelect('SELECT fic_id FROM fic_refresh_states')
        .map((row) => row.read<String>('fic_id'))
        .get();
    final ficIds = await db
        .customSelect('SELECT id FROM fics')
        .map((row) => row.read<String>('id'))
        .get();
    final version = await db.customSelect('PRAGMA user_version').getSingle();

    expect(refreshIds, ['kept']);
    expect(ficIds, ['kept']);
    expect(await db.select(db.purgedFics).get(), isEmpty);
    expect(version.read<int>('user_version'), 7);
  });

  test('upgrading from v6 gives existing fics empty pairings', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = Database(
      NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute('CREATE TABLE fics (id TEXT NOT NULL PRIMARY KEY)')
            ..execute("INSERT INTO fics (id) VALUES ('old')")
            ..execute('PRAGMA user_version = 6');
        },
      ),
    );
    addTearDown(db.close);

    final row = await db.customSelect('SELECT pairings FROM fics').getSingle();

    expect(row.read<String>('pairings'), '[]');
  });
}
