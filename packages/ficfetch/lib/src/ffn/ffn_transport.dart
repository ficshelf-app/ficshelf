import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http2/transport.dart';

import '../exceptions.dart';
import 'ffn_crypto.dart';

const ffnAppSupported = true;
const ffnAppHosts = ['v3.geolb.com', 'v3d.geolb.com', '69.67.149.83'];
const _port = 443;
const _frameHeaderLength = 16;

/// `[0x02, 0, 0, 0]` followed by the RSA-OAEP encrypted AES session key.
Uint8List ffnHandshake(Uint8List sessionKey) => Uint8List.fromList([
  0x02,
  0x00,
  0x00,
  0x00,
  ...rsaOaepEncrypt(ffnPublicKey, sessionKey),
]);

/// Reassembles TCP chunks into whole frames and yields each decrypted payload.
Stream<Uint8List> decryptFrames(
  Stream<List<int>> incoming,
  Uint8List key,
) async* {
  var buffered = Uint8List(0);
  await for (final chunk in incoming) {
    buffered = Uint8List.fromList([...buffered, ...chunk]);
    while (buffered.length >= _frameHeaderLength) {
      final bodyLength = buffered[13] << 16 | buffered[14] << 8 | buffered[15];
      final frameLength = _frameHeaderLength + bodyLength;
      if (buffered.length < frameLength) break;
      yield unframePacket(key, buffered.sublist(0, frameLength));
      buffered = buffered.sublist(frameLength);
    }
  }
}

/// An HTTP/2 connection tunnelled through FanFiction.Net's encrypted TCP
/// protocol.
class FfnTransport {
  FfnTransport._(this._socket, this._outgoingDone, this.connection);

  final Socket _socket;
  final Future<void> _outgoingDone;
  final ClientTransportConnection connection;

  /// Tries each host in order and returns the first that completes the
  /// HTTP/2 SETTINGS exchange.
  static Future<FfnTransport> connect({
    List<String> hosts = ffnAppHosts,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final failures = <String>[];
    for (final host in hosts) {
      try {
        return await _connectTo(host, timeout);
      } on Object catch (e) {
        failures.add('$host: $e');
      }
    }
    throw FetchException(
      'Could not reach FanFiction.Net app servers (${failures.join('; ')})',
    );
  }

  static Future<FfnTransport> _connectTo(String host, Duration timeout) async {
    final key = randomBytes(32);
    final socket = await Socket.connect(host, _port, timeout: timeout);
    try {
      socket.add(ffnHandshake(key));

      final outgoing = StreamController<List<int>>();
      final outgoingDone = socket.addStream(
        outgoing.stream.map(
          (chunk) => framePacket(key, Uint8List.fromList(chunk)),
        ),
      )..ignore();

      final connection = ClientTransportConnection.viaStreams(
        decryptFrames(socket, key),
        outgoing.sink,
      );
      await connection.onInitialPeerSettingsReceived.timeout(timeout);
      return FfnTransport._(socket, outgoingDone, connection);
    } on Object {
      socket.destroy();
      rethrow;
    }
  }

  Future<void> close() async {
    await connection.finish();
    await _outgoingDone;
    await _socket.close();
  }
}
