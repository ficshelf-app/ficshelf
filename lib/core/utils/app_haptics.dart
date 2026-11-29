import 'dart:async';

import 'package:flutter/services.dart';

abstract final class AppHaptics {
  static void select() => unawaited(HapticFeedback.selectionClick());

  static void step() => unawaited(HapticFeedback.lightImpact());

  static void confirm() => unawaited(HapticFeedback.mediumImpact());

  static void error() => unawaited(HapticFeedback.vibrate());

  static void celebrate() => unawaited(HapticFeedback.heavyImpact());
}
