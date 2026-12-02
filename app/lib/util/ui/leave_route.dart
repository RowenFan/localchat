import 'package:flutter/widgets.dart';

/// Leaves the route that [context] belongs to, at most once.
///
/// A page can ask to leave more than once: a button closes the session and
/// pops, then the rebuild caused by the closed session asks again while the
/// page is still mounted in its exit animation. A plain [NavigatorState.pop]
/// would then pop the route below (e.g. the home page) and leave a blank window.
void leaveRoute(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route == null || !route.isActive) return;
  final navigator = Navigator.of(context);
  if (route.isCurrent) {
    navigator.pop();
  } else {
    navigator.removeRoute(route);
  }
}
