import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

/// Test helper utilities for FicShelf tests

/// Creates an in-memory database for testing
/// This ensures each test gets a fresh, isolated database
Database createTestDatabase() {
  return Database(NativeDatabase.memory());
}

/// Fake data generators

/// Generates a test Fic with default values
FicsCompanion createTestFic({
  String? title,
  String? author,
  int? words,
  FicStatus? status,
  ReadStatus? readStatus,
  int? chapters,
  String? description,
  int? rating,
  String? review,
  DateTime? finishedAt,
  List<String>? tags,
}) {
  return .insert(
    title: title ?? 'Test Fic',
    author: author ?? 'Test Author',
    words: words ?? 10000,
    status: status ?? FicStatus.ongoing,
    readStatus: readStatus ?? ReadStatus.unread,
    chapters: chapters != null ? Value(chapters) : const Value.absent(),
    description: description != null ? Value(description) : const Value.absent(),
    rating: rating != null ? Value(rating) : const Value.absent(),
    review: review != null ? Value(review) : const Value.absent(),
    tags: tags != null ? Value(_encodeTags(tags)) : const Value.absent(),
    finishedAt: finishedAt != null ? Value(finishedAt) : const Value.absent(),
  );
}

/// Generates a test AppUser with default values
AppUser createTestAppUser({
  String? id,
  String? email,
  String? name,
  UserType? type,
  DateTime? createdAt,
}) {
  return AppUser(
    id: id ?? 'test-user-id',
    email: email ?? 'test@example.com',
    name: name ?? 'Test User',
    createdAt: createdAt ?? DateTime(2024, 1, 1),
    type: type ?? UserType.offline,
  );
}

/// Generates multiple test fics for batch operations
List<FicsCompanion> createTestFicsList(int count, {FicStatus? status}) {
  return .generate(
    count,
    (i) => createTestFic(
      title: 'Test Fic $i',
      author: 'Test Author $i',
      words: 10000 + (i * 1000),
      status: status ?? FicStatus.ongoing,
    ),
  );
}

/// DateTime helpers

/// Creates a fixed DateTime for testing (prevents time-related flakiness)
DateTime testDateTime({int year = 2024, int month = 1, int day = 1}) {
  return DateTime(year, month, day);
}

/// Creates a list of DateTimes for date range testing
List<DateTime> createTestDateRange({int days = 7}) {
  final now = DateTime(2024, 6, 15);
  return .generate(days, (i) => now.subtract(Duration(days: i)));
}

/// Custom matchers

/// Matcher that checks if a DateTime is the same date (ignores time)
Matcher isSameDateAs(DateTime expected) {
  return _IsSameDateAs(expected);
}

/// Matcher that checks if a fic has a specific status
Matcher isFicWithStatus(FicStatus status) {
  return _IsFicWithStatus(status);
}

/// Private matcher implementations

class _IsSameDateAs extends Matcher {
  final DateTime expected;

  _IsSameDateAs(this.expected);

  @override
  bool matches(covariant DateTime item, Map matchState) {
    return item.year == expected.year && item.month == expected.month && item.day == expected.day;
  }

  @override
  Description describe(Description description) {
    return description.add('same date as $expected');
  }
}

class _IsFicWithStatus extends Matcher {
  final FicStatus expectedStatus;

  _IsFicWithStatus(this.expectedStatus);

  @override
  bool matches(covariant Fic item, Map matchState) {
    return item.status == expectedStatus;
  }

  @override
  Description describe(Description description) {
    return description.add('fic with status $expectedStatus');
  }
}

/// Helper functions

/// Encodes tags list to JSON string for database storage
String _encodeTags(List<String> tags) {
  return '[${tags.map((t) => '"$t"').join(',')}]';
}

/// Cleans up database after tests
/// Call this in tearDown() to ensure proper cleanup
Future<void> cleanupTestDatabase(Database db) async {
  await db.close();
}

/// Pauses execution for async operations to complete
/// Use this when testing effects or delayed operations
Future<void> pumpAndSettle({Duration duration = const Duration(milliseconds: 100)}) {
  return Future.delayed(duration);
}
