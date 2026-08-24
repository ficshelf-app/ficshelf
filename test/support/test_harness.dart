import 'package:auto_route/auto_route.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/network/dto/supabase_fic.dart';
import 'package:ficshelf/features/milestones/milestone_service.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/trash_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

Database createInMemoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return Database(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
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
  TestLocalAuthentication(this.available);

  final bool available;

  @override
  Future<bool> get canCheckBiometrics async => available;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    return available ? [BiometricType.fingerprint] : [];
  }
}

Future<void> resetTestPreferences([Map<String, Object> initialValues = const {}]) async {
  SharedPreferences.setMockInitialValues(initialValues);
}

Future<void> resetTestDependencies() async {
  await dotenv.load(isOptional: true);
  await getIt.reset();
}

class TestAppHarness {
  final Database database;
  final SupabaseClient supabase;
  final SyncService syncService;
  final UserService userService;
  final MilestoneService milestoneService;
  final AppRouter router;

  const TestAppHarness({
    required this.database,
    required this.supabase,
    required this.syncService,
    required this.userService,
    required this.milestoneService,
    required this.router,
  });

  Future<void> dispose() async {
    await resetTestDependencies();
    await database.close();
  }
}

Future<TestAppHarness> registerTestAppHarness({AppUser? currentUser}) async {
  await resetTestDependencies();

  final database = createInMemoryDatabase();
  final errorReporter = ErrorReporter();
  final settings = Settings(
    localAuth: TestLocalAuthentication(false),
    secureStore: TestSecureSettingsStore(),
  );
  await settings.initialize();
  final milestoneService = await MilestoneService.create();
  final supabase = SupabaseClient(
    'https://test.supabase.co',
    'test-anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final syncService = await SyncService.create(
    database.ficsDao,
    database.shelvesDao,
    supabase,
    errorReporter,
  );
  final userService = await UserService.create(database.ficsDao, syncService, supabase);

  if (currentUser != null) {
    userService.currentUser.value = currentUser;
  }

  getIt.registerSingleton<Database>(database);
  getIt.registerSingleton(database.ficsDao);
  getIt.registerSingleton(database.shelvesDao);
  getIt.registerSingleton<ErrorReporter>(errorReporter);
  getIt.registerSingleton<Settings>(settings);
  getIt.registerSingleton<MilestoneService>(milestoneService);
  getIt.registerSingleton<SupabaseClient>(supabase);
  getIt.registerSingleton<Auth>(supabase.auth);
  getIt.registerSingleton<SyncService>(syncService);
  getIt.registerSingleton<TrashService>(TrashService(database.ficsDao, supabase));
  getIt.registerSingleton<UserService>(userService);

  final router = AppRouter();
  getIt.registerSingleton<AppRouter>(router);

  return TestAppHarness(
    database: database,
    supabase: supabase,
    syncService: syncService,
    userService: userService,
    milestoneService: milestoneService,
    router: router,
  );
}

Future<void> pumpRouterApp(
  WidgetTester tester, {
  required RootStackRouter router,
  Size size = const Size(1200, 1200),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;

  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(MaterialApp.router(routerConfig: router.config()));
  await tester.pumpAndSettle();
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
    createdAt: const .absent(),
    updatedAt: const .absent(),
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
