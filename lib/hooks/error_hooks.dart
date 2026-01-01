import 'package:ficshelf/utils/error_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

ErrorReportingService useErrorReporter() {
  return useMemoized(() => errorReporter);
}
