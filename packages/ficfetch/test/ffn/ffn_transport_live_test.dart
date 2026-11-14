@Tags(['live'])
library;

import 'package:ficfetch/src/ffn/ffn_transport.dart';
import 'package:test/test.dart';

void main() {
  test('connects and receives the server HTTP/2 SETTINGS', () async {
    final transport = await FfnTransport.connect();
    addTearDown(transport.close);

    expect(transport.connection.isOpen, isTrue);
  });
}
