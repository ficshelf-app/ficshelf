import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/shell_transitions.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/user_service.dart';

@AutoRouterConfig(replaceInRouteName: 'Screen,Route')
class AppRouter extends RootStackRouter {
  Future<void> untilReady() {
    if (hasEntries) return Future.value();
    final ready = Completer<void>();
    void onChange() {
      if (!hasEntries) return;
      removeListener(onChange);
      ready.complete();
    }

    addListener(onChange);
    return ready.future;
  }

  @override
  RouteType get defaultRouteType => const .material(enablePredictiveBackGesture: true);

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: LayoutRoute.page,
      guards: [AuthGuard()],
      children: [
        _shellRoute('', DashboardRoute.page),
        _shellRoute('library', LibraryRoute.page),
        _shellRoute('settings', SettingsRoute.page),
        _shellRoute('trash', TrashRoute.page),
        _shellRoute('milestones', MilestonesRoute.page),
        _shellRoute('shelves', ShelvesRoute.page),
      ],
    ),
    CustomRoute<void>(
      path: '/add',
      page: AddRoute.page,
      guards: [AuthGuard()],
      transitionsBuilder: slideUpTransition,
      enablePredictiveBackGesture: true,
      predictiveBackPageTransitionsBuilder: slideUpTransition,
    ),
    AutoRoute(
      path: '/library/:ficId',
      page: DetailsRoute.page,
      guards: [AuthGuard()],
      allowSnapshotting: false,
    ),
    AutoRoute(path: '/library/:ficId/download', page: DownloadRoute.page, guards: [AuthGuard()]),
    CustomRoute<void>(
      path: '/library/:ficId/edit',
      page: EditRoute.page,
      guards: [AuthGuard()],
      transitionsBuilder: slideUpTransition,
      enablePredictiveBackGesture: true,
      predictiveBackPageTransitionsBuilder: slideUpTransition,
    ),
    CustomRoute<void>(
      path: '/wrapped/:year',
      page: WrappedStoryRoute.page,
      guards: [AuthGuard()],
      transitionsBuilder: slideUpTransition,
      enablePredictiveBackGesture: true,
      predictiveBackPageTransitionsBuilder: slideUpTransition,
    ),
    AutoRoute(path: '/settings/about', page: AboutRoute.page, allowSnapshotting: false),
    AutoRoute(path: '/login', page: LoginRoute.page, allowSnapshotting: false),
    AutoRoute(path: '/register', page: RegisterRoute.page, allowSnapshotting: false),
    AutoRoute(path: '/logout', page: LogoutRoute.page),
  ];
}

CustomRoute<void> _shellRoute(String path, PageInfo page) => CustomRoute<void>(
  path: path,
  page: page,
  transitionsBuilder: shellTransition,
  enablePredictiveBackGesture: true,
  predictiveBackPageTransitionsBuilder: shellTransition,
);

class AuthGuard extends AutoRouteGuard {
  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) {
    final loggedIn = getIt<UserService>().currentUser.value != null;
    final path = resolver.route.path;
    final isAuthRoute = path == '/login' || path == '/register';

    if (!loggedIn) {
      if (isAuthRoute) {
        resolver.next();
      } else {
        router.replace(const LoginRoute());
      }
    } else {
      if (isAuthRoute) {
        router.replace(DashboardRoute());
      } else {
        resolver.next();
      }
    }
  }
}
