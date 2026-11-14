import 'dart:convert';
import 'dart:typed_data';

import 'package:ficfetch/src/ffn/ffn_crypto.dart';
import 'package:ficfetch/src/ffn/ffn_transport.dart';
import 'package:test/test.dart';

Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  final key = Uint8List.fromList(List.generate(32, (i) => i));

  test('handshake is the 4-byte header plus a 512-byte encrypted key', () {
    final handshake = ffnHandshake(key);
    expect(handshake, hasLength(516));
    expect(handshake.sublist(0, 4), [0x02, 0x00, 0x00, 0x00]);
  });

  group('decryptFrames', () {
    final first = bytes('first payload');
    final second = bytes('second payload');
    final wire = Uint8List.fromList([
      ...framePacket(key, first),
      ...framePacket(key, second),
    ]);

    test('splits frames coalesced into one TCP chunk', () async {
      final frames = await decryptFrames(Stream.value(wire), key).toList();
      expect(frames, [first, second]);
    });

    test('reassembles frames split across TCP chunks', () async {
      final bytewise = Stream.fromIterable(wire.map((b) => [b]));
      final frames = await decryptFrames(bytewise, key).toList();
      expect(frames, [first, second]);
    });
  });
}
