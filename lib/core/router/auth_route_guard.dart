import 'app_routes.dart';

/// A feature-independent snapshot consumed by the router.
enum RouteAuthStatus { unknown, unauthenticated, authenticated }

String? authRedirect(RouteAuthStatus status, String path) {
  if (status == RouteAuthStatus.unknown) {
    return path == AppRoutes.splash ? null : AppRoutes.splash;
  }
  if (status == RouteAuthStatus.unauthenticated) {
    return path == AppRoutes.login ? null : AppRoutes.login;
  }
  if (path == AppRoutes.login || path == AppRoutes.splash) {
    return AppRoutes.home;
  }
  return null;
}
