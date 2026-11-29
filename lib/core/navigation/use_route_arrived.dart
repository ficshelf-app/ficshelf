import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

const _routeArrivedProgress = 0.8;
const _routeArrivedFallback = Duration(milliseconds: 700);

bool useRouteArrived() {
  final animation = ModalRoute.of(useContext())?.animation;
  final hasArrived = useState(animation == null);
  useEffect(() {
    if (animation == null) return null;
    void onTick() {
      if (animation.value >= _routeArrivedProgress) hasArrived.value = true;
    }

    animation.addListener(onTick);
    final fallback = Timer(_routeArrivedFallback, () => hasArrived.value = true);
    return () {
      animation.removeListener(onTick);
      fallback.cancel();
    };
  }, [animation]);
  return hasArrived.value;
}
