import 'package:flutter/foundation.dart';
import 'package:ficshelf/services/connection_service.dart';

final connected = ConnectionService().connected;

ValueNotifier<bool> useConnected() => connected;
