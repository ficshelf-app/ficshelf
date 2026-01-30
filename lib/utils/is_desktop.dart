import 'dart:io';

import 'package:flutter/foundation.dart';

bool get kIsDesktop => kIsWeb || Platform.isMacOS || Platform.isWindows || Platform.isLinux;
bool get kIsMobile => Platform.isAndroid || Platform.isIOS || Platform.isFuchsia;
