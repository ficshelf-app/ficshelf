import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/database/shelves_table.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ficshelf/database/fics_table.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

@singleton
@DriftDatabase(tables: [Fics, Shelves, FicShelves], daos: [FicsDao, ShelvesDao])
class Database extends _$Database {
  Database([QueryExecutor? e]) : super(e ?? _openConnection());

  @factoryMethod
  static Database create() => Database();

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();

        await into(shelves).insert(
          const ShelfCompanion(
            name: Value('Favorites'),
            color: Value('red'),
            icon: Value('favorite'),
          ),
        );
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // We added the icon column in v2
          await m.addColumn(shelves, shelves.icon);
        }
      },
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'ficshelf.db',
      native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      web: DriftWebOptions(
        sqlite3Wasm: .parse('sqlite3.wasm'),
        driftWorker: .parse('drift_worker.dart.js'),
      ),
    );
  }
}
