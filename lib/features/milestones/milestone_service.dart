import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@singleton
class MilestoneService {
  new();
  static const _prefsKey = 'seenMilestones';

  final Set<String> _seenIds = {};
  late SharedPreferences _prefs;

  @factoryMethod
  static Future<MilestoneService> create() async {
    final service = MilestoneService();
    await service.initialize();
    return service;
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs.getStringList(_prefsKey) ?? [];
    _seenIds.addAll(saved);
  }

  bool isSeen(String id) => _seenIds.contains(id);

  /// Returns the IDs of milestones that are newly unlocked (threshold met,
  /// but not yet seen by the user).
  List<String> checkUnlocked(MilestoneStats stats) {
    return kAllMilestones
        .where((m) => m.isUnlocked(stats) && !isSeen(m.id))
        .map((m) => m.id)
        .toList();
  }

  Future<void> markSeen(String milestoneId) async {
    _seenIds.add(milestoneId);
    await _prefs.setStringList(_prefsKey, _seenIds.toList());
  }

  Future<void> markSeenAll(List<String> milestoneIds) async {
    _seenIds.addAll(milestoneIds);
    await _prefs.setStringList(_prefsKey, _seenIds.toList());
  }
}
