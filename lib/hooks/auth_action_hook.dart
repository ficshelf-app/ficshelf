import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthActionHookResult {
  final ValueNotifier<bool> isLoading;
  final ValueNotifier<String?> errorMessage;
  final Future<void> Function() run;

  AuthActionHookResult({
    required this.isLoading,
    required this.errorMessage,
    required this.run,
  });
}

AuthActionHookResult useAuthAction(
  Future<void> Function() authFunction, {
  VoidCallback? onSuccess,
}) {
  final isLoading = useState(false);
  final errorMessage = useState<String?>(null);

  final run = useCallback(() async {
    errorMessage.value = null;
    isLoading.value = true;
    try {
      await authFunction();
      onSuccess?.call();
    } on AuthException catch (e) {
      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = 'An unexpected error occurred.';
    } finally {
      isLoading.value = false;
    }
  }, [authFunction, onSuccess]);

  return AuthActionHookResult(
    isLoading: isLoading,
    errorMessage: errorMessage,
    run: run,
  );
}
