import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/network/dto/supabase_fic.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

Database createInMemoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return Database(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
}

Future<Settings> createTestSettings({bool biometricsAvailable = false}) async {
  SharedPreferences.setMockInitialValues({});
  final settings = Settings(
    localAuth: TestLocalAuthentication(biometricsAvailable),
    secureStore: TestSecureSettingsStore(),
  );
  await settings.initialize();
  return settings;
}

void registerTestDeps(Database db, {Settings? settings, ErrorReporter? errorReporter}) {
  getIt
    ..registerSingleton<Database>(db)
    ..registerSingleton<FicsDao>(db.ficsDao)
    ..registerSingleton<ShelvesDao>(db.shelvesDao)
    ..registerSingleton<MilestonesDao>(db.milestonesDao)
    ..registerSingleton<RefreshDao>(db.refreshDao)
    ..registerSingleton<ErrorReporter>(errorReporter ?? ErrorReporter());
  if (settings != null) getIt.registerSingleton<Settings>(settings);
}

class RecordingErrorReporter extends ErrorReporter {
  int logCalls = 0;
  final messages = <String?>[];

  @override
  void handle(dynamic error, StackTrace? stackTrace, {BuildContext? context, String? message}) {
    messages.add(message);
    log(error, stackTrace);
  }

  @override
  void log(dynamic error, StackTrace? stackTrace) {
    logCalls++;
  }
}

class RecordingSyncService extends Fake implements SyncService {
  final List<String> syncCalls = [];
  Exception? error;
  bool applyingRemoteChanges = false;
  Completer<void>? gate;
  int clearSyncStateCalls = 0;
  int abortCalls = 0;

  @override
  bool get isApplyingRemoteChanges => applyingRemoteChanges;

  @override
  Future<int> sync(String userId) async {
    if (error != null) throw error!;
    syncCalls.add(userId);
    await gate?.future;
    return 0;
  }

  @override
  Future<void> clearSyncState() async {
    clearSyncStateCalls++;
  }

  @override
  void abortInFlightSync() {
    abortCalls++;
  }
}

class TestSecureSettingsStore implements SecureSettingsStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class TestLocalAuthentication extends LocalAuthentication {
  new(this.available);

  final bool available;

  @override
  Future<bool> isDeviceSupported() async => available;
}

class FakeUserService extends Fake implements UserService {
  @override
  final ValueNotifier<AppUser?> currentUser = ValueNotifier<AppUser?>(null);

  @override
  String? get onlineUserId => currentUser.value?.onlineId;

  int deleteAccountCalls = 0;
  Exception? deleteAccountError;

  @override
  Future<void> deleteAccount() async {
    deleteAccountCalls++;
    if (deleteAccountError case final error?) throw error;
  }
}

class FakeAutoSyncService extends Fake implements AutoSyncService {
  int startCalls = 0;
  int stopCalls = 0;

  @override
  final ValueNotifier<bool> isRunning = ValueNotifier<bool>(true);

  @override
  Future<void> start() async {
    startCalls++;
  }

  @override
  void stop() {
    stopCalls++;
  }
}

Fic createTestFic({
  String? id,
  String? title,
  String? author,
  int? words,
  String? source,
  String? description,
  int? chapters,
  FicStatus? status,
  ReadStatus? readStatus,
  int? readChapter,
  int? rating,
  String? review,
  String? tags,
  String? pairings,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? addedAt,
  DateTime? finishedAt,
  DateTime? modifiedAt,
  bool? isDeleted,
}) {
  final now = DateTime.now().toUtc();
  return Fic(
    id: id ?? const Uuid().v4(),
    title: title ?? 'Test Fic',
    author: author ?? 'Test Author',
    words: words ?? 10000,
    source: source,
    description: description ?? 'A test description',
    chapters: chapters ?? 10,
    status: status ?? FicStatus.complete,
    readStatus: readStatus ?? ReadStatus.unread,
    readChapter: readChapter ?? 0,
    rating: rating,
    review: review,
    tags: tags ?? '[]',
    pairings: pairings ?? '[]',
    createdAt: createdAt,
    updatedAt: updatedAt,
    addedAt: addedAt ?? now,
    finishedAt: finishedAt,
    modifiedAt: modifiedAt ?? now,
    isDeleted: isDeleted ?? false,
  );
}

FicsCompanion createTestFicsCompanion({
  String? id,
  String? title,
  String? author,
  int? words,
  Value<String?>? source,
  Value<String?>? description,
  Value<int?>? chapters,
  FicStatus? status,
  ReadStatus? readStatus,
  Value<int?>? readChapter,
  Value<int?>? rating,
  Value<String?>? review,
  String? tags,
  String? pairings,
  DateTime? addedAt,
  Value<DateTime?>? finishedAt,
  DateTime? modifiedAt,
  bool? isDeleted,
}) {
  final now = DateTime.now().toUtc();
  return FicsCompanion(
    id: id != null ? Value(id) : const Value.absent(),
    title: Value(title ?? 'Test Fic'),
    author: Value(author ?? 'Test Author'),
    words: Value(words ?? 10000),
    source: source ?? const Value.absent(),
    description: description ?? const Value('A test description'),
    chapters: chapters ?? const Value(10),
    status: Value(status ?? .complete),
    readStatus: Value(readStatus ?? .unread),
    readChapter: readChapter ?? const Value(0),
    rating: rating ?? const Value.absent(),
    review: review ?? const Value.absent(),
    tags: Value(tags ?? '[]'),
    pairings: Value(pairings ?? '[]'),
    addedAt: addedAt != null ? Value(addedAt) : Value(now),
    finishedAt: finishedAt ?? const Value.absent(),
    modifiedAt: modifiedAt != null ? Value(modifiedAt) : Value(now),
    isDeleted: isDeleted != null ? Value(isDeleted) : const Value(false),
  );
}

Shelf createTestShelf({
  String? id,
  String? name,
  String? color,
  String? description,
  String? icon,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? modifiedAt,
  bool? isDeleted,
}) {
  final now = DateTime.now().toUtc();
  return Shelf(
    id: id ?? const Uuid().v4(),
    name: name ?? 'Test Shelf',
    color: color,
    description: description,
    icon: icon,
    createdAt: createdAt ?? now,
    updatedAt: updatedAt,
    modifiedAt: modifiedAt ?? now,
    isDeleted: isDeleted ?? false,
  );
}

ShelfCompanion createTestShelfCompanion({
  Value<String>? id,
  String? name,
  Value<String?>? color,
  Value<String?>? description,
  Value<String?>? icon,
  Value<DateTime>? createdAt,
  Value<DateTime?>? updatedAt,
  Value<DateTime>? modifiedAt,
  bool? isDeleted,
}) {
  return ShelfCompanion(
    id: id ?? const Value.absent(),
    name: Value(name ?? 'Test Shelf'),
    color: color ?? const Value.absent(),
    description: description ?? const Value.absent(),
    icon: icon ?? const Value.absent(),
    createdAt: createdAt ?? const Value.absent(),
    updatedAt: updatedAt ?? const Value.absent(),
    modifiedAt: modifiedAt ?? const Value.absent(),
    isDeleted: isDeleted != null ? Value(isDeleted) : const Value(false),
  );
}

AppUser createTestAppUser({
  String? id,
  String? email,
  String? name,
  DateTime? createdAt,
  UserType? type,
}) {
  return AppUser(
    id: id ?? 'test-user-id',
    email: email ?? 'test@example.com',
    name: name ?? 'Test User',
    createdAt: createdAt ?? DateTime.now().toUtc(),
    type: type ?? UserType.online,
  );
}

SupabaseFic createTestSupabaseFic({
  String? id,
  String? userId,
  String? title,
  String? author,
  int? words,
  String? source,
  String? description,
  int? chapters,
  String? status,
  String? readStatus,
  int? readChapter,
  int? rating,
  String? review,
  String? tags,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? addedAt,
  DateTime? finishedAt,
  DateTime? modifiedAt,
  bool? isDeleted,
}) {
  final now = DateTime.now().toUtc();
  return SupabaseFic(
    id: id ?? const Uuid().v4(),
    userId: userId ?? 'test-user-id',
    title: title ?? 'Test Fic',
    author: author ?? 'Test Author',
    words: words ?? 10000,
    source: source,
    description: description ?? 'A test description',
    chapters: chapters ?? 10,
    status: status ?? FicStatus.complete.value,
    readStatus: readStatus ?? ReadStatus.unread.value,
    readChapter: readChapter ?? 0,
    rating: rating,
    review: review,
    tags: tags ?? '[]',
    createdAt: createdAt,
    updatedAt: updatedAt,
    addedAt: addedAt ?? now,
    finishedAt: finishedAt,
    modifiedAt: modifiedAt ?? now,
    isDeleted: isDeleted ?? false,
  );
}
