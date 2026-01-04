import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/fic.dart';

class FicRepository {
  static final FicRepository _instance = ._internal();

  factory FicRepository() {
    return _instance;
  }

  FicRepository._internal();

  static Future<void> initialize({required String url, required String anonKey}) async {
    await Supabase.initialize(url: url, anonKey: anonKey);
  }

  SupabaseClient get client => Supabase.instance.client;
  GoTrueClient get auth => client.auth;
  User? get currentUser => auth.currentUser;

  Future<List<Fic>> getFics({
    required String userId,
    required Map<String, dynamic> filters,
    required int pageKey,
    required int pageSize,
  }) async {
    final params = {'user_id': userId, ...filters};

    List<dynamic> returnedFics = await client
        .rpc("fic_search", params: params)
        .range(pageKey, pageKey + pageSize - 1);

    return returnedFics.map((doc) => Fic.fromJson(doc)).toList();
  }

  Future<Fic> getFic(int ficId) async {
    final data = await client.from('fics').select().eq('id', ficId).single();
    return Fic.fromJson(data);
  }

  Future<void> updateFicRating(int ficId, int? rating) async {
    await client.from('fics').update({'rating': rating}).eq('id', ficId);
  }

  Future<void> deleteFic(int ficId) async {
    await client.from('fics').delete().eq('id', ficId);
  }

  Future<void> createFic(Map<String, dynamic> data) async {
    await client.from('fics').insert(data);
  }

  Future<void> updateFic(int ficId, Map<String, dynamic> data) async {
    await client.from('fics').update(data).eq('id', ficId);
  }

  Future<void> updateFicStatus(
    int ficId,
    ReadStatus status, {
    DateTime? finishedAt,
    int? readChapter,
  }) async {
    final data = {
      'read_status': status.value,
      'finished_at': finishedAt?.toIso8601String(),
      'read_chapter': readChapter,
    };
    await client.from('fics').update(data).eq('id', ficId);
  }

  Future<void> updateFicReadChapter(int ficId, int chapter) async {
    await client.from('fics').update({'read_chapter': chapter}).eq('id', ficId);
  }

  Future<void> updateFicFinishedAt(int ficId, DateTime? finishedAt) async {
    await client
        .from('fics')
        .update({'finished_at': finishedAt?.toIso8601String()})
        .eq('id', ficId);
  }

  Future<List<Fic>> getReadingFics(String userId, int limit) async {
    final data = await client
        .from('fics')
        .select()
        .eq('user', userId)
        .eq('read_status', ReadStatus.reading.value)
        .order('updated_at', ascending: false)
        .limit(limit);
    return (data as List).map((e) => Fic.fromJson(e)).toList();
  }

  Future<List<Fic>> getRecentlyFinishedFics(String userId, int limit) async {
    final data = await client
        .from('fics')
        .select()
        .eq('user', userId)
        .eq('read_status', 'finished')
        .order('finished_at', ascending: false)
        .limit(limit);
    return (data as List).map((e) => Fic.fromJson(e)).toList();
  }

  Future<List<Fic>> getLatestUnreadFics(String userId, int limit) async {
    final data = await client
        .from('fics')
        .select()
        .eq('user', userId)
        .eq('read_status', 'unread')
        .order('added_at')
        .limit(limit);
    return (data as List).map((e) => Fic.fromJson(e)).toList();
  }

  Future<int> getAuthorsReadCount(String userId, {DateTime? startDate, DateTime? endDate}) async {
    var query = client
        .from('fics')
        .select('author, count()')
        .eq('user', userId)
        .eq('read_status', 'finished');

    if (startDate != null && endDate != null) {
      query = query
          .gte('finished_at', startDate.toIso8601String())
          .lte('finished_at', endDate.add(const Duration(days: 1)).toIso8601String());
    }

    final data = await query;
    return data.length;
  }

  Future<int?> getFicsReadCount(String userId, {DateTime? startDate, DateTime? endDate}) async {
    var query = client
        .from('fics')
        .select('fic_count:id.count()')
        .eq('user', userId)
        .eq('read_status', 'finished');

    if (startDate != null && endDate != null) {
      query = query
          .gte('finished_at', startDate.toIso8601String())
          .lte('finished_at', endDate.add(const Duration(days: 1)).toIso8601String());
    }

    final data = await query.single();
    return data['fic_count'] as int?;
  }

  Future<int?> getWordsReadCount(String userId, {DateTime? startDate, DateTime? endDate}) async {
    var query = client
        .from('fics')
        .select('word_count:words.sum()')
        .eq('user', userId)
        .eq('read_status', 'finished');

    if (startDate != null && endDate != null) {
      query = query
          .gte('finished_at', startDate.toIso8601String())
          .lte('finished_at', endDate.add(const Duration(days: 1)).toIso8601String());
    }

    final data = await query.single();
    return data['word_count'] as int?;
  }

  Future<List<Map<String, dynamic>>> exportUserData(String userId) async {
    final data = await client.from('fics').select().eq('user', userId).order('id');
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> importUserData(List<Map<String, dynamic>> data) async {
    await client.from('fics').upsert(data);
  }

  Future<int> getFicCount(String userId) async {
    final data = await client
        .from('fics')
        .select('fic_count:id.count()')
        .eq('user', userId)
        .single();
    return data['fic_count'] as int;
  }

  Future<Fic?> getFicForSource(String source) async {
    try {
      final data = await client.from('fics').select().eq('source', source).single();
      return Fic.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
