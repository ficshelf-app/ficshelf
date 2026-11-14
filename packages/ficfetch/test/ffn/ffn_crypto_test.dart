import 'dart:convert';
import 'dart:typed_data';

import 'package:ficfetch/src/ffn/ffn_crypto.dart';
import 'package:test/test.dart';

Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  final key = Uint8List.fromList(List.generate(32, (i) => i));

  group('RSA-OAEP', () {
    test('encrypts to a 512-byte randomized block', () {
      final message = Uint8List(32);
      final a = rsaOaepEncrypt(ffnPublicKey, message);
      final b = rsaOaepEncrypt(ffnPublicKey, message);
      expect(a, hasLength(512));
      expect(a, isNot(b));
    });
  });

  group('packet framing', () {
    test('round-trips a payload', () {
      final payload = bytes('PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n');
      final frame = framePacket(key, payload);

      expect(frame[12], 0x00);
      final length = (frame[13] << 16) | (frame[14] << 8) | frame[15];
      expect(frame, hasLength(16 + length));
      expect(length, payload.length + 16);
      expect(unframePacket(key, frame), payload);
    });

    test('decompresses frames flagged as Zstandard', () {
      final payload = bytes('hello zstd');
      final rawZstdFrame = Uint8List.fromList([
        0x28, 0xB5, 0x2F, 0xFD, // magic
        0x20, payload.length, // single-segment descriptor + content size
        (payload.length << 3) | 1, 0x00, 0x00, // last raw block header
        ...payload,
      ]);
      final frame = framePacket(key, rawZstdFrame, flags: 0x02);

      expect(unframePacket(key, frame), payload);
    });
  });
}
