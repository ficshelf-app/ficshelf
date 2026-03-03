import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@singleton
class HapticsService {
  HapticsService();

  Future<void> light() async {
    await HapticFeedback.lightImpact();
  }

  Future<void> medium() async {
    await HapticFeedback.mediumImpact();
  }

  Future<void> heavy() async {
    await HapticFeedback.heavyImpact();
  }

  Future<void> selection() async {
    await HapticFeedback.selectionClick();
  }
}
