import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/foundation.dart';

bool get kIsWebDesktop =>
    MyPlatform.isDesktop ||
    (kIsWeb &&
        (defaultTargetPlatform == .windows ||
            defaultTargetPlatform == .macOS ||
            defaultTargetPlatform == .linux));
