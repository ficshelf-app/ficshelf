import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/fics_table.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/milestones_table.dart';
import 'package:ficshelf/core/database/purged_fics_table.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/database/shelves_table.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

List<String> _decodeStringList(String json) {
  final decoded = jsonDecode(json);
  return decoded is List ? decoded.whereType<String>().toList() : [];
}

extension FicTags on Fic {
  List<String> get tagList => _decodeStringList(tags);
  List<String> get pairingList => _decodeStringList(pairings);
  List<String> get fandomList => _decodeStringList(fandoms);
  List<String> get characterList => _decodeStringList(characters);
}

const _ao3BuiltInTags = [
  'General Audiences',
  'Teen And Up Audiences',
  'Mature',
  'Explicit',
  'Not Rated',
  'Creator Chose Not To Use Archive Warnings',
  'No Archive Warnings Apply',
  'Graphic Depictions Of Violence',
  'Major Character Death',
  'Rape/Non-Con',
  'Underage Sex',
  'Underage',
  'F/F',
  'F/M',
  'Gen',
  'M/M',
  'Multi',
  'Other',
];

@singleton
@DriftDatabase(
  tables: [Fics, Shelves, FicShelves, MilestoneUnlocks, FicRefreshStates, PurgedFics],
  daos: [FicsDao, ShelvesDao, MilestonesDao, RefreshDao],
)
class Database extends _$Database {
  new([@ignoreParam QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.addColumn(shelves, shelves.icon);
        }
        if (from < 3) {
          await m.addColumn(shelves, shelves.isDeleted);
          await m.addColumn(ficShelves, ficShelves.isDeleted);
        }
        if (from < 4) {
          await m.createTable(milestoneUnlocks);
        }
        if (from < 5) {
          await m.createTable(ficRefreshStates);
        }
        if (from < 6) {
          await customStatement(
            'DELETE FROM fic_refresh_states WHERE fic_id NOT IN (SELECT id FROM fics)',
          );
          await m.createTable(purgedFics);
        }
        if (from < 7) {
          await m.addColumn(fics, fics.pairings);
        }
        if (from < 8) {
          await m.addColumn(fics, fics.fandoms);
          await m.addColumn(fics, fics.characters);
          await _stripAo3BuiltInTags();
        }
      },
    );
  }

  Future<void> _stripAo3BuiltInTags() => customStatement(
    '''
    UPDATE fics SET tags = (
      SELECT json_group_array(value) FROM (
        SELECT value FROM json_each(fics.tags)
        WHERE value NOT IN (SELECT value FROM json_each(?1))
        ORDER BY key
      )
    )
    WHERE source LIKE '%archiveofourown.org%'
    ''',
    [jsonEncode(_ao3BuiltInTags)],
  );

  Future<void> clearAllData() async {
    await transaction(() async {
      await delete(ficShelves).go();
      await delete(shelves).go();
      await delete(fics).go();
      await delete(milestoneUnlocks).go();
      await delete(ficRefreshStates).go();
      await delete(purgedFics).go();
    });
  }

  Future<Map<String, dynamic>> exportLibraryData() async {
    final exportedFics = await select(fics)
        .map(
          (row) => row.toJson()
            ..['tags'] = row.tagList
            ..['pairings'] = row.pairingList
            ..['fandoms'] = row.fandomList
            ..['characters'] = row.characterList,
        )
        .get();
    final exportedShelves = await shelvesDao.exportShelves();
    final exportedAssignments = await shelvesDao.exportFicShelves();
    final exportedUnlocks = await milestonesDao.queryUnlocks().map((row) => row.toJson()).get();

    return {
      'type': 'ficshelf_backup',
      'version': 3,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'fics': exportedFics,
      'shelves': exportedShelves,
      'fic_shelves': exportedAssignments,
      'milestone_unlocks': exportedUnlocks,
    };
  }

  Future<void> importLibraryData(Object? data) async {
    if (data is List) {
      await ficsDao.importFics(_castJsonList(data));
      return;
    }

    if (data is! Map) {
      throw const FormatException('Invalid import file. Expected a backup object or fic list.');
    }

    final payload = data.map((key, value) => MapEntry(key.toString(), value));
    final importedFics = _castJsonList(payload['fics']);
    final importedShelves = _castJsonList(payload['shelves']);
    final importedAssignments = _castJsonList(payload['fic_shelves']);
    final importedUnlocks = _castJsonList(payload['milestone_unlocks']);

    await transaction(() async {
      final rekeyedFics = await ficsDao.importFics(importedFics);
      await shelvesDao.importShelves(importedShelves);
      await shelvesDao.importFicShelves(importedAssignments, ficIdRemap: rekeyedFics);
      await milestonesDao.importUnlocks(importedUnlocks);
    });
  }

  List<Map<String, dynamic>> _castJsonList(Object? value) {
    if (value == null) {
      return const [];
    }

    if (value is! List) {
      throw const FormatException('Invalid import file. Expected a list of JSON objects.');
    }

    return value
        .map<Map<String, dynamic>>((item) {
          if (item is! Map) {
            throw const FormatException('Invalid import file. Expected each item to be an object.');
          }

          return item.map((key, value) => MapEntry(key.toString(), value));
        })
        .toList(growable: false);
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'ficshelf.db',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
        shareAcrossIsolates: true,
      ),
      web: DriftWebOptions(
        sqlite3Wasm: .parse('sqlite3.wasm'),
        driftWorker: .parse('drift_worker.dart.js'),
      ),
    );
  }
}
