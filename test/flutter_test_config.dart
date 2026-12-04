import 'dart:async';

import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_test/flutter_test.dart';

/// `testWidgets` passes its own `binding.defaultTestTimeout` (10 minutes) to
/// package:test, which overrides `dart_test.yaml` and the `--timeout` CLI
/// flag. A pending future inside the FakeAsync zone (e.g. a runtime font
/// fetch) therefore stalls the runner for 10 minutes per test unless the
/// binding itself is overridden.
class _FastFailBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  Timeout get defaultTestTimeout => const Timeout(Duration(seconds: 30));
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  _FastFailBinding();
  CustomShimmer.disableShimmer = true;
  await testMain();
}
