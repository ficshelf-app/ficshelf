import 'package:http2/transport.dart';

import '../exceptions.dart';

const ffnAppSupported = false;

/// Stand-in for platforms without raw TCP sockets (web).
class FfnTransport {
  static Future<FfnTransport> connect() => Future.error(
    const FetchException(
      'The FanFiction.net app API needs raw sockets, which this platform lacks',
    ),
  );

  ClientTransportConnection get connection => throw UnsupportedError('web');

  Future<void> close() async {}
}
