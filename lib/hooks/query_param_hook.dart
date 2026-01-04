import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

/// A hook that synchronizes a state object with the URL query parameters.
ValueNotifier<T> useQueryState<T>({
  required T Function(Map<String, String> params) fromParams,
  required Map<String, String> Function(T state) toParams,
}) {
  final context = useContext();
  final GoRouterState routerState = .of(context);

  // Initialize state from current URL parameters
  final state = useState<T>(
    useMemoized(() => fromParams(routerState.uri.queryParameters), []),
  );

  // Sync state if URL changes externally (e.g., browser back button)
  useEffect(() {
    final newState = fromParams(routerState.uri.queryParameters);
    if (newState != state.value) {
      state.value = newState;
    }
    return null;
  }, [routerState.uri.toString()]);

  // Update URL when state changes
  useEffect(() {
    final currentParams = routerState.uri.queryParameters;
    final newParams = toParams(state.value);

    if (!_mapEquals(currentParams, newParams)) {
      final newUri = routerState.uri.replace(queryParameters: newParams);
      // We wrap this in a microtask to avoid "setState() or markNeedsBuild() called during build"
      // because context.replace triggers a rebuild of the Router.
      Future.microtask(() {
        if (context.mounted) {
          context.replace(newUri.toString());
        }
      });
    }
    return null;
  }, [state.value]);

  return state;
}

bool _mapEquals(Map<String, String> a, Map<String, String> b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (a[key] != b[key]) return false;
  }
  return true;
}
