import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/router.gr.dart';

extension ShellNavigation on StackRouter {
  void goToShellDestination(PageRouteInfo target) {
    if (topRoute.name == target.routeName) return;
    if (target.routeName == DashboardRoute.name) {
      popUntilRoot();
    } else if (topRoute.name == DashboardRoute.name) {
      push(target);
    } else {
      replaceAll([DashboardRoute(), target]);
    }
  }
}
