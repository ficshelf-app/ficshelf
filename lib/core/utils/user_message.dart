import 'dart:async';
import 'dart:io' show SocketException;

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/fetch_failure_message.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _offline = "Can't reach the server. Check your connection and try again.";
const _sessionExpired = 'Your session expired. Sign in again.';
const _signInFailed = "Couldn't sign in. Check your details and try again.";

String userMessage(Object? error) => switch (error) {
  FetchException() => fetchFailureMessage(error, manualEntry: false),
  UnsupportedUrlException() =>
    "This URL isn't supported yet. Currently supports AO3, FanFiction.net, SIYE, and Wattpad.",
  AuthRequiredException() => 'This AO3 work requires login. Add your session token in Settings.',
  StoryNotFoundException() => 'Story not found. Check the URL and try again.',
  ChapterLimitException(:final message) => message,
  AuthFailedException(:final message) when _isTechnicalLoginFailure(message) => _signInFailed,
  AuthFailedException(:final message) => message,
  ParseException() => "Couldn't read that page. The site may have changed.",
  AuthRetryableFetchException() ||
  http.ClientException() ||
  TimeoutException() ||
  SocketException() => _offline,
  AuthSessionMissingException() || AuthInvalidJwtException() => _sessionExpired,
  AuthApiException(
    code: 'session_expired' || 'session_not_found' || 'refresh_token_not_found' || 'bad_jwt',
  ) =>
    _sessionExpired,
  AuthApiException(:final message) || AuthWeakPasswordException(:final message) => message,
  AuthException() => _signInFailed,
  PostgrestException(code: 'PGRST301') => _sessionExpired,
  PostgrestException() => "The server couldn't complete that. Try again later.",
  LocalAuthException(:final code) => _localAuthMessage(code),
  FormatException() => "Couldn't read that data. Check the file or link and try again.",
  _ => 'Something went wrong. Try again.',
};

bool _isTechnicalLoginFailure(String message) =>
    message.startsWith('AO3 login failed') || message.startsWith('Login failed');

String _localAuthMessage(LocalAuthExceptionCode code) => switch (code) {
  LocalAuthExceptionCode.userCanceled ||
  LocalAuthExceptionCode.systemCanceled ||
  LocalAuthExceptionCode.userRequestedFallback => 'Authentication was cancelled.',
  LocalAuthExceptionCode.noCredentialsSet || LocalAuthExceptionCode.noBiometricsEnrolled =>
    'Set up a screen lock or biometrics in your device settings first.',
  LocalAuthExceptionCode.noBiometricHardware ||
  LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
    "Biometrics aren't available on this device right now.",
  LocalAuthExceptionCode.temporaryLockout ||
  LocalAuthExceptionCode.biometricLockout => 'Too many failed attempts. Try again later.',
  _ => "Couldn't verify your identity. Try again.",
};
