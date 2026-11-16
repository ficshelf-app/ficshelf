import 'dart:async';

import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/refresh_catch_up.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

void useRefreshCatchUp() {
  final catchUp = getIt<RefreshCatchUp>();

  useEffect(() {
    unawaited(catchUp.run());
    return null;
  }, const []);

  useOnAppLifecycleStateChange((_, current) {
    if (current == .resumed) unawaited(catchUp.run());
  });
}
