// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:auto_route/auto_route.dart' as _i12;
import 'package:ficshelf/routes/auth/login_screen.dart' as _i8;
import 'package:ficshelf/routes/auth/logout_screen.dart' as _i9;
import 'package:ficshelf/routes/auth/register_screen.dart' as _i10;
import 'package:ficshelf/routes/dashboard/dashboard_screen.dart' as _i2;
import 'package:ficshelf/routes/fics/deleted/deleted_screen.dart' as _i3;
import 'package:ficshelf/routes/fics/details/details_screen.dart' as _i5;
import 'package:ficshelf/routes/fics/edit/edit_screen.dart' as _i4;
import 'package:ficshelf/routes/fics/library/library_screen.dart' as _i6;
import 'package:ficshelf/routes/layout.dart' as _i7;
import 'package:ficshelf/routes/settings/about_screen.dart' as _i1;
import 'package:ficshelf/routes/settings/settings_screen.dart' as _i11;
import 'package:flutter/material.dart' as _i13;

/// generated route for
/// [_i1.AboutScreen]
class AboutRoute extends _i12.PageRouteInfo<void> {
  const AboutRoute({List<_i12.PageRouteInfo>? children})
    : super(AboutRoute.name, initialChildren: children);

  static const String name = 'AboutRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i1.AboutScreen();
    },
  );
}

/// generated route for
/// [_i2.DashboardScreen]
class DashboardRoute extends _i12.PageRouteInfo<DashboardRouteArgs> {
  DashboardRoute({
    _i13.Key? key,
    DateTime? start,
    DateTime? end,
    String? preset,
    String? category,
    List<_i12.PageRouteInfo>? children,
  }) : super(
         DashboardRoute.name,
         args: DashboardRouteArgs(
           key: key,
           start: start,
           end: end,
           preset: preset,
           category: category,
         ),
         rawQueryParams: {
           'start': start,
           'end': end,
           'preset': preset,
           'category': category,
         },
         initialChildren: children,
       );

  static const String name = 'DashboardRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<DashboardRouteArgs>(
        orElse: () => DashboardRouteArgs(
          start: queryParams.get('start'),
          end: queryParams.get('end'),
          preset: queryParams.optString('preset'),
          category: queryParams.optString('category'),
        ),
      );
      return _i2.DashboardScreen(
        key: args.key,
        start: args.start,
        end: args.end,
        preset: args.preset,
        category: args.category,
      );
    },
  );
}

class DashboardRouteArgs {
  const DashboardRouteArgs({
    this.key,
    this.start,
    this.end,
    this.preset,
    this.category,
  });

  final _i13.Key? key;

  final DateTime? start;

  final DateTime? end;

  final String? preset;

  final String? category;

  @override
  String toString() {
    return 'DashboardRouteArgs{key: $key, start: $start, end: $end, preset: $preset, category: $category}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DashboardRouteArgs) return false;
    return key == other.key &&
        start == other.start &&
        end == other.end &&
        preset == other.preset &&
        category == other.category;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      start.hashCode ^
      end.hashCode ^
      preset.hashCode ^
      category.hashCode;
}

/// generated route for
/// [_i3.DeletedFicsScreen]
class DeletedFicsRoute extends _i12.PageRouteInfo<void> {
  const DeletedFicsRoute({List<_i12.PageRouteInfo>? children})
    : super(DeletedFicsRoute.name, initialChildren: children);

  static const String name = 'DeletedFicsRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i3.DeletedFicsScreen();
    },
  );
}

/// generated route for
/// [_i4.FicAddScreen]
class FicAddRoute extends _i12.PageRouteInfo<FicAddRouteArgs> {
  FicAddRoute({_i13.Key? key, String? url, List<_i12.PageRouteInfo>? children})
    : super(
        FicAddRoute.name,
        args: FicAddRouteArgs(key: key, url: url),
        rawQueryParams: {'url': url},
        initialChildren: children,
      );

  static const String name = 'FicAddRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<FicAddRouteArgs>(
        orElse: () => FicAddRouteArgs(url: queryParams.optString('url')),
      );
      return _i4.FicAddScreen(key: args.key, url: args.url);
    },
  );
}

class FicAddRouteArgs {
  const FicAddRouteArgs({this.key, this.url});

  final _i13.Key? key;

  final String? url;

  @override
  String toString() {
    return 'FicAddRouteArgs{key: $key, url: $url}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FicAddRouteArgs) return false;
    return key == other.key && url == other.url;
  }

  @override
  int get hashCode => key.hashCode ^ url.hashCode;
}

/// generated route for
/// [_i5.FicDetailsScreen]
class FicDetailsRoute extends _i12.PageRouteInfo<FicDetailsRouteArgs> {
  FicDetailsRoute({
    _i13.Key? key,
    required String ficId,
    List<_i12.PageRouteInfo>? children,
  }) : super(
         FicDetailsRoute.name,
         args: FicDetailsRouteArgs(key: key, ficId: ficId),
         rawPathParams: {'ficId': ficId},
         initialChildren: children,
       );

  static const String name = 'FicDetailsRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<FicDetailsRouteArgs>(
        orElse: () => FicDetailsRouteArgs(ficId: pathParams.getString('ficId')),
      );
      return _i5.FicDetailsScreen(key: args.key, ficId: args.ficId);
    },
  );
}

class FicDetailsRouteArgs {
  const FicDetailsRouteArgs({this.key, required this.ficId});

  final _i13.Key? key;

  final String ficId;

  @override
  String toString() {
    return 'FicDetailsRouteArgs{key: $key, ficId: $ficId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FicDetailsRouteArgs) return false;
    return key == other.key && ficId == other.ficId;
  }

  @override
  int get hashCode => key.hashCode ^ ficId.hashCode;
}

/// generated route for
/// [_i4.FicEditScreen]
class FicEditRoute extends _i12.PageRouteInfo<FicEditRouteArgs> {
  FicEditRoute({
    _i13.Key? key,
    String? url,
    String? ficId,
    List<_i12.PageRouteInfo>? children,
  }) : super(
         FicEditRoute.name,
         args: FicEditRouteArgs(key: key, url: url, ficId: ficId),
         rawPathParams: {'ficId': ficId},
         rawQueryParams: {'url': url},
         initialChildren: children,
       );

  static const String name = 'FicEditRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final queryParams = data.queryParams;
      final args = data.argsAs<FicEditRouteArgs>(
        orElse: () => FicEditRouteArgs(
          url: queryParams.optString('url'),
          ficId: pathParams.optString('ficId'),
        ),
      );
      return _i4.FicEditScreen(key: args.key, url: args.url, ficId: args.ficId);
    },
  );
}

class FicEditRouteArgs {
  const FicEditRouteArgs({this.key, this.url, this.ficId});

  final _i13.Key? key;

  final String? url;

  final String? ficId;

  @override
  String toString() {
    return 'FicEditRouteArgs{key: $key, url: $url, ficId: $ficId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FicEditRouteArgs) return false;
    return key == other.key && url == other.url && ficId == other.ficId;
  }

  @override
  int get hashCode => key.hashCode ^ url.hashCode ^ ficId.hashCode;
}

/// generated route for
/// [_i6.FicLibraryScreen]
class FicLibraryRoute extends _i12.PageRouteInfo<FicLibraryRouteArgs> {
  FicLibraryRoute({
    _i13.Key? key,
    String? q,
    String? status,
    String? sort,
    String? order,
    String? preset,
    DateTime? start,
    DateTime? end,
    int? rating,
    List<_i12.PageRouteInfo>? children,
  }) : super(
         FicLibraryRoute.name,
         args: FicLibraryRouteArgs(
           key: key,
           q: q,
           status: status,
           sort: sort,
           order: order,
           preset: preset,
           start: start,
           end: end,
           rating: rating,
         ),
         rawQueryParams: {
           'q': q,
           'status': status,
           'sort': sort,
           'order': order,
           'preset': preset,
           'start': start,
           'end': end,
           'rating': rating,
         },
         initialChildren: children,
       );

  static const String name = 'FicLibraryRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<FicLibraryRouteArgs>(
        orElse: () => FicLibraryRouteArgs(
          q: queryParams.optString('q'),
          status: queryParams.optString('status'),
          sort: queryParams.optString('sort'),
          order: queryParams.optString('order'),
          preset: queryParams.optString('preset'),
          start: queryParams.get('start'),
          end: queryParams.get('end'),
          rating: queryParams.optInt('rating'),
        ),
      );
      return _i6.FicLibraryScreen(
        key: args.key,
        q: args.q,
        status: args.status,
        sort: args.sort,
        order: args.order,
        preset: args.preset,
        start: args.start,
        end: args.end,
        rating: args.rating,
      );
    },
  );
}

class FicLibraryRouteArgs {
  const FicLibraryRouteArgs({
    this.key,
    this.q,
    this.status,
    this.sort,
    this.order,
    this.preset,
    this.start,
    this.end,
    this.rating,
  });

  final _i13.Key? key;

  final String? q;

  final String? status;

  final String? sort;

  final String? order;

  final String? preset;

  final DateTime? start;

  final DateTime? end;

  final int? rating;

  @override
  String toString() {
    return 'FicLibraryRouteArgs{key: $key, q: $q, status: $status, sort: $sort, order: $order, preset: $preset, start: $start, end: $end, rating: $rating}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FicLibraryRouteArgs) return false;
    return key == other.key &&
        q == other.q &&
        status == other.status &&
        sort == other.sort &&
        order == other.order &&
        preset == other.preset &&
        start == other.start &&
        end == other.end &&
        rating == other.rating;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      q.hashCode ^
      status.hashCode ^
      sort.hashCode ^
      order.hashCode ^
      preset.hashCode ^
      start.hashCode ^
      end.hashCode ^
      rating.hashCode;
}

/// generated route for
/// [_i7.LayoutScreen]
class LayoutRoute extends _i12.PageRouteInfo<void> {
  const LayoutRoute({List<_i12.PageRouteInfo>? children})
    : super(LayoutRoute.name, initialChildren: children);

  static const String name = 'LayoutRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i7.LayoutScreen();
    },
  );
}

/// generated route for
/// [_i8.LoginScreen]
class LoginRoute extends _i12.PageRouteInfo<void> {
  const LoginRoute({List<_i12.PageRouteInfo>? children})
    : super(LoginRoute.name, initialChildren: children);

  static const String name = 'LoginRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i8.LoginScreen();
    },
  );
}

/// generated route for
/// [_i9.LogoutScreen]
class LogoutRoute extends _i12.PageRouteInfo<void> {
  const LogoutRoute({List<_i12.PageRouteInfo>? children})
    : super(LogoutRoute.name, initialChildren: children);

  static const String name = 'LogoutRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i9.LogoutScreen();
    },
  );
}

/// generated route for
/// [_i10.RegisterScreen]
class RegisterRoute extends _i12.PageRouteInfo<void> {
  const RegisterRoute({List<_i12.PageRouteInfo>? children})
    : super(RegisterRoute.name, initialChildren: children);

  static const String name = 'RegisterRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i10.RegisterScreen();
    },
  );
}

/// generated route for
/// [_i11.SettingsScreen]
class SettingsRoute extends _i12.PageRouteInfo<void> {
  const SettingsRoute({List<_i12.PageRouteInfo>? children})
    : super(SettingsRoute.name, initialChildren: children);

  static const String name = 'SettingsRoute';

  static _i12.PageInfo page = _i12.PageInfo(
    name,
    builder: (data) {
      return const _i11.SettingsScreen();
    },
  );
}
