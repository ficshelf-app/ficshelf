import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Make values static, to avoid hot restart bug
Map<String, GlobalValue> _globalValues = {};

GlobalHookResult<T> useGlobalState<T>(String key, T initialValue) {
  final globalValue = GlobalStateHook.getGlobalValue(key, initialValue);

  // Triggers rebuild when global value changes
  useValueListenable(globalValue.notifier);

  return GlobalHookResult(
    globalValue.notifier,
    (newValue) => globalValue.setValue(newValue, key),
  );
}

// More low level access to the global value
GlobalValue<T> useGlobalStateListener<T>(
  String key,
  T initial,
  Function(T) listener,
) {
  final globalValue = GlobalStateHook.getGlobalValue(key, initial);

  useEffect(() {
    listenerRef() => listener(globalValue.notifier.value);
    globalValue.notifier.addListener(listenerRef);
    return () => globalValue.notifier.removeListener(listenerRef);
  }, []);

  return globalValue;
}

class GlobalStateHook {
  static void clearGlobalValues() {
    _globalValues.clear();
  }

  static void setGlobalValue<T>(String key, GlobalValue<T> gv) {
    _globalValues.putIfAbsent(key, () => gv);
  }

  static GlobalValue<T> getGlobalValue<T>(String key, T initial) {
    if (!_globalValues.containsKey(key)) {
      _globalValues[key] = _createGlobalValue<T>(key, initial);
    }

    final GlobalValue<T> globalValue = _globalValues[key]! as GlobalValue<T>;

    return globalValue;
  }

  static void setGlobalValueValue<T>(
    String key,
    T value, {
    bool persisted = false,
    Serializer<T>? serializer,
  }) {
    final gv = getGlobalValue(key, value);
    gv.setValue(value);
  }

  static GlobalValue<T> _createGlobalValue<T>(String key, T initial) {
    return GlobalValue<T>(ValueNotifier<T>(initial));
  }
}

abstract class Serializer<T> {
  abstract final T Function(String str) deserialize;
  abstract final String Function(T value) serialize;
}

class InlineSerializer<T> extends Serializer<T> {
  @override
  final T Function(String str) deserialize;
  @override
  final String Function(T value) serialize;

  InlineSerializer({required this.deserialize, required this.serialize});
}

class GlobalValue<T> {
  final ValueListenable<T> notifier;

  GlobalValue(ValueNotifier<T> this.notifier);

  void setValue(T newValue, [String? key]) {
    (notifier as ValueNotifier).value = newValue;
  }
}

class GlobalHookResult<T> {
  late final ValueListenable<T> _valueHolder;
  late final Function(T newValue) _onChange;

  GlobalHookResult(this._valueHolder, this._onChange);

  T get value {
    return _valueHolder.value;
  }

  set value(T value) {
    _onChange(value);
  }
}
