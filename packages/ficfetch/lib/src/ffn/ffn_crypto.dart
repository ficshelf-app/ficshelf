import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart' show ZstdDecoder;
import 'package:pointycastle/export.dart';

final ffnPublicKey = RSAPublicKey(
  BigInt.parse(
    'c60470d8fe0f67710989eaf48853de15d3d2eadeffe159aa47e6d2a096c079ec'
    '633291fe7cf6160e29407aea4d928e4cc64595af2ec381b6ce8be476410cbe50'
    '2e019b688765e3b0e09776474670827b7387369188e4ac0d0a0191a9dcce7587'
    '2d8bda54d428226316777661541acde9e0f5dd5ccc0ffe97d5561f909b6f43b8'
    '59f8d1723f680bff9744935b81ca41d8d55854859a2118e6d555b27cccd8f9d8'
    '6d63eca521d19d1f1b1485efc07b2b76ef0ef7d2133ac043f5798a313b475df4'
    '9fcf031c468b21db5b4806f2785e01056046e600dfb3f25b87f16c76dc35239e'
    'dd90823edb7fc9d9304e19e61c9b07025b2b7d4c67e7946297c0564b525bf02f'
    '009cc98927b6d7a4bab33494ae29e8c08ddb115cce1b778808957c8e1a28a81f'
    '3249bd042d5ccf698623cdf2c7bb83012e3900ab0c2e5c403df14e1844d5e096'
    '63b2898d5fe067ef2c1c1ead9851c8bf2a9e24c72160e0ca8c82369f1a27848f'
    '316d285b55402f6b13364c5347f06b94025eb7fa2412af32fdffd6651afe1fc9'
    '52cad242605290c27fe2a887cbf1b9bf2e0d114c5310c48ed44268db510bf494'
    '7d043f445c619b7244fea2c95839dc0f2b6d41b6f36be73b101d9271a5ed8f3c'
    '36f8144a66bc31a70f179d481e7c6cd2eb22bbc3637e30749d445e583ef752dc'
    '4233bd27a6d919d908f88ed4de8b0ad63ed6cd6699332ad18531adcaa0a2aa91',
    radix: 16,
  ),
  BigInt.from(65537),
);

const _frameHeaderLength = 16;
const _ivLength = 12;
const _zstdFlag = 0x02;

final _random = Random.secure();

Uint8List randomBytes(int length) =>
    Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

Uint8List rsaOaepEncrypt(RSAPublicKey key, Uint8List message) {
  final cipher = OAEPEncoding.withSHA256(RSAEngine())
    ..init(true, PublicKeyParameter<RSAPublicKey>(key));
  return cipher.process(message);
}

Uint8List _aesGcm(
  bool forEncryption,
  Uint8List key,
  Uint8List iv,
  Uint8List data,
) {
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      forEncryption,
      AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)),
    );
  return cipher.process(data);
}

/// Frame layout: `[12B IV][1B flags][3B big-endian length][ciphertext + tag]`.
Uint8List framePacket(Uint8List key, Uint8List payload, {int flags = 0}) {
  final iv = randomBytes(_ivLength);
  final body = _aesGcm(true, key, iv, payload);
  return (BytesBuilder(copy: false)
        ..add(iv)
        ..add([
          flags,
          body.length >> 16 & 0xFF,
          body.length >> 8 & 0xFF,
          body.length & 0xFF,
        ])
        ..add(body))
      .toBytes();
}

/// Decrypts (and Zstandard-decompresses, when flagged) one complete frame.
Uint8List unframePacket(Uint8List key, Uint8List frame) {
  final iv = frame.sublist(0, _ivLength);
  final flags = frame[_ivLength];
  final payload = _aesGcm(false, key, iv, frame.sublist(_frameHeaderLength));
  return flags & _zstdFlag == 0
      ? payload
      : Uint8List.fromList(ZstdDecoder().decodeBytes(payload));
}

/// Decrypts the `b` parameter of a `fanfiction://.../potato_logic` deep link.
String decryptPotatoLogic(String base64Payload) {
  final cipher = CBCBlockCipher(AESEngine())
    ..init(
      false,
      ParametersWithIV(
        KeyParameter(Uint8List.fromList(utf8.encode('TurtleMonkey3647'))),
        Uint8List.fromList(utf8.encode('MonkeyTurtle*8^%')),
      ),
    );
  final encrypted = base64.decode(base64Payload);
  final decrypted = Uint8List(encrypted.length);
  for (var i = 0; i < encrypted.length; i += cipher.blockSize) {
    cipher.processBlock(encrypted, i, decrypted, i);
  }
  return utf8.decode(decrypted.where((b) => b != 0).toList());
}
