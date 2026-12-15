import 'package:url_launcher/url_launcher.dart';

import 'settings_service.dart';

/// Hands navigation off to Google Maps or Waze installed on the head unit.
class NavigationLauncher {
  final Future<bool> Function(Uri uri) _launch;

  NavigationLauncher({Future<bool> Function(Uri uri)? launch})
    : _launch = launch ?? ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));

  static Uri uriFor(NavApp app, {String? destination}) {
    final dest = destination?.trim() ?? '';
    switch (app) {
      case NavApp.waze:
        return dest.isEmpty
            ? Uri.parse('https://waze.com/ul')
            : Uri.https('waze.com', '/ul', {'q': dest, 'navigate': 'yes'});
      case NavApp.googleMaps:
        return dest.isEmpty
            ? Uri.parse('https://www.google.com/maps')
            : Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': dest});
    }
  }

  /// Returns false when no app could open the link.
  Future<bool> open(NavApp app, {String? destination}) async {
    try {
      return await _launch(uriFor(app, destination: destination));
    } catch (_) {
      return false;
    }
  }
}
