import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A [HttpClientAdapter] that always answers with HTTP 500, so services
/// wired to a bare [Dio] fail fast in tests instead of hitting the network.
class FailingDioAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString('', 500);
  }
}
