import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/shell_transitions.dart';
import 'package:ficshelf/router.gr.dart';

extension ShellNavigation on StackRouter {
  void goToShellDestination(PageRouteInfo target) {
    if (topRoute.name == target.routeName) return;
    if (target.routeName == DashboardRoute.name) {
      popUntilRoot();
    } else if (topRoute.name == DashboardRoute.name) {
      prepareShellTransition(from: topRoute.name, to: target.routeName);
      push(target);
    } else {
      prepareShellTransition(from: topRoute.name, to: target.routeName);
      replaceAll([DashboardRoute(), target]);
    }
  }
}
