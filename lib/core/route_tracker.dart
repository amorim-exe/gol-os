import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Navigator shared with overlays that live above it, such as the notch.
final appNavigatorKey = GlobalKey<NavigatorState>();

/// Name of the page on screen ('/', '/music'...). Dialogs and sheets don't
/// count: the page under them is still the one shown.
class RouteTracker extends NavigatorObserver {
  final current = ValueNotifier<String?>('/');
  final _pages = <Route<dynamic>>[];

  void _update() {
    void apply() => current.value = _pages.isEmpty ? null : _pages.last.settings.name;
    // The navigator may report a change while it is building: wait for the frame.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => apply());
    } else {
      apply();
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // The first page of a (new) navigator starts the history over.
    if (previousRoute == null) _pages.clear();
    if (route is PageRoute) _pages.add(route);
    _update();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _pages.remove(route);
    _update();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _pages.remove(route);
    _update();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _pages.indexOf(oldRoute);
    if (i >= 0 && newRoute is PageRoute) {
      _pages[i] = newRoute;
    } else if (i >= 0) {
      _pages.removeAt(i);
    }
    _update();
  }
}

final routeTracker = RouteTracker();
