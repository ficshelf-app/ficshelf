import 'dart:async';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const offline = "Can't reach the server. Check your connection and try again.";
  const sessionExpired = 'Your session expired. Sign in again.';
  const generic = 'Something went wrong. Try again.';

  test('maps transport failures to the connection sentence', () {
    expect(userMessage(AuthRetryableFetchException(message: 'SocketException: no route')), offline);
    expect(userMessage(http.ClientException('Connection refused')), offline);
    expect(userMessage(TimeoutException('too slow')), offline);
  });

  test('maps fetch failures without the manual entry advice', () {
    final withStatus = userMessage(
      const FetchException('AO3 returned status 503', statusCode: 503, site: Site.ao3),
    );
    final withoutStatus = userMessage(const FetchException('Request timed out after 20s'));

    expect(withStatus, startsWith('AO3 is refusing requests (503).'));
    expect(withoutStatus, startsWith("Couldn't fetch details."));
    expect(withStatus, isNot(contains('by hand')));
    expect(withoutStatus, isNot(contains('by hand')));
  });

  test('maps the other ficfetch failures', () {
    expect(
      userMessage(const UnsupportedUrlException('Unsupported URL host: x')),
      contains('supported'),
    );
    expect(userMessage(const StoryNotFoundException('missing')), startsWith('Story not found'));
    expect(userMessage(const ParseException('no title')), startsWith("Couldn't read that page"));
  });

  test('keeps readable login failures and hides technical ones', () {
    expect(
      userMessage(const AuthFailedException("The password or user name you entered doesn't match")),
      "The password or user name you entered doesn't match",
    );
    final technical = userMessage(
      const AuthFailedException('AO3 login failed: no session cookie returned (status 302)'),
    );
    expect(technical, isNot(contains('302')));
  });

  test('maps supabase auth and postgrest errors', () {
    expect(
      userMessage(const AuthApiException('Invalid login credentials')),
      'Invalid login credentials',
    );
    expect(userMessage(AuthSessionMissingException()), sessionExpired);
    expect(userMessage(const AuthApiException('gone', code: 'session_expired')), sessionExpired);
    expect(
      userMessage(const AuthException('SocketException: boom at 10.0.0.1')),
      isNot(contains('10.0.0.1')),
    );
    expect(
      userMessage(const PostgrestException(message: 'JWT expired', code: 'PGRST301')),
      sessionExpired,
    );
    expect(
      userMessage(const PostgrestException(message: 'relation "x" does not exist', code: '42P01')),
      isNot(contains('relation')),
    );
  });

  test('maps local auth failures by code', () {
    const cancelled = LocalAuthException(code: LocalAuthExceptionCode.userCanceled);
    const locked = LocalAuthException(code: LocalAuthExceptionCode.temporaryLockout);
    const unknown = LocalAuthException(
      code: LocalAuthExceptionCode.unknownError,
      description: 'secret detail',
    );

    expect(userMessage(cancelled), 'Authentication was cancelled.');
    expect(userMessage(locked), startsWith('Too many failed attempts'));
    expect(userMessage(unknown), isNot(contains('secret detail')));
  });

  test('maps format errors to a data sentence', () {
    final message = userMessage(const FormatException('Unexpected character at 3'));

    expect(message, startsWith("Couldn't read that data."));
    expect(message, isNot(contains('Unexpected')));
  });

  test('never echoes unknown input', () {
    expect(userMessage(Exception('boom')), generic);
    expect(userMessage(StateError('boom')), generic);
    expect(userMessage(null), generic);
  });
}
