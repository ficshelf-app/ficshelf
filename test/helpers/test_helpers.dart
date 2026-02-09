import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Creates an in-memory Drift database for testing
Database createInMemoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return Database(NativeDatabase.memory());
}

/// Creates a test Fic object with optional field overrides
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
  final now = DateTime.now();
  return Fic(
    id: id ?? const Uuid().v4(),
    title: title ?? 'Test Fic Title',
    author: author ?? 'Test Author',
    words: words ?? 10000,
    source: source,
    description: description ?? 'A test fanfiction description',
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

/// Creates a test FicsCompanion for database inserts with optional field overrides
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
  final now = DateTime.now();
  return FicsCompanion(
    id: id != null ? Value(id) : const Value.absent(),
    title: Value(title ?? 'Test Fic Title'),
    author: Value(author ?? 'Test Author'),
    words: Value(words ?? 10000),
    source: source ?? const Value.absent(),
    description: description ?? const Value('A test fanfiction description'),
    chapters: chapters != null ? Value(chapters.value) : const Value(10),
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

/// Creates a test SupabaseFic object with optional field overrides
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
  final now = DateTime.now();
  return SupabaseFic(
    id: id ?? const Uuid().v4(),
    userId: userId ?? 'test-user-id',
    title: title ?? 'Test Fic Title',
    author: author ?? 'Test Author',
    words: words ?? 10000,
    source: source,
    description: description ?? 'A test fanfiction description',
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

/// Creates a test AppUser with optional field overrides
AppUser createTestAppUser({
  String? id,
  String? email,
  String? name,
  DateTime? createdAt,
  UserType? type,
}) {
  final now = DateTime.now();
  return AppUser(
    id: id ?? 'test-user-id',
    email: email ?? 'test@example.com',
    name: name ?? 'Test User',
    createdAt: createdAt ?? now,
    type: type ?? UserType.online,
  );
}

/// Creates a mock SharedPreferences with predefined values
MockSharedPreferences createMockSharedPreferences({
  String? userType,
  String? userId,
  String? userEmail,
  String? userName,
  String? userCreatedAt,
  String? lastSyncAt,
}) {
  final mockPrefs = MockSharedPreferences();

  // Setup mock returns
  when(mockPrefs.getString('user_type')).thenReturn(userType);
  when(mockPrefs.getString('user_id')).thenReturn(userId);
  when(mockPrefs.getString('user_email')).thenReturn(userEmail);
  when(mockPrefs.getString('user_name')).thenReturn(userName);
  when(mockPrefs.getString('user_created_at')).thenReturn(userCreatedAt);
  when(mockPrefs.getString('last_sync_at')).thenReturn(lastSyncAt);

  return mockPrefs;
}

/// Mock class for SharedPreferences
class MockSharedPreferences extends Mock implements SharedPreferences {}

/// Creates a test Shelf object with optional field overrides
Shelf createTestShelf({
  String? id,
  String? name,
  String? color,
  String? description,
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
    createdAt: createdAt ?? now,
    updatedAt: updatedAt,
    modifiedAt: modifiedAt ?? now,
  );
}

/// Creates a test ShelvesCompanion for database inserts with optional field overrides
ShelvesCompanion createTestShelvesCompanion({
  Value<String>? id,
  String? name,
  Value<String?>? color,
  Value<String?>? description,
  Value<DateTime>? createdAt,
  Value<DateTime?>? updatedAt,
  Value<DateTime>? modifiedAt,
  Value<bool>? isDeleted,
}) {
  return ShelvesCompanion(
    id: id ?? const Value.absent(),
    name: Value(name ?? 'Test Shelf'),
    color: color ?? const Value.absent(),
    description: description ?? const Value.absent(),
    createdAt: createdAt ?? const Value.absent(),
    updatedAt: updatedAt ?? const Value.absent(),
    modifiedAt: modifiedAt ?? const Value.absent(),
  );
}
