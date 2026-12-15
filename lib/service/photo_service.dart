import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

const supportedImageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'];

/// The user's picture shown on the dashboard. The chosen file is copied into
/// the app's storage so it survives reboots and the original being deleted.
class PhotoService extends ChangeNotifier {
  final SharedPreferences _prefs;
  final Future<Directory> Function() _storageDir;

  static const _key = 'dashboardPhoto';

  PhotoService(this._prefs, this._storageDir);

  /// Path of the current picture, or null when there is none.
  String? get path {
    final saved = _prefs.getString(_key);
    return (saved != null && File(saved).existsSync()) ? saved : null;
  }

  /// Copies the picked image and makes it the dashboard picture.
  /// Returns false when the file isn't a supported image.
  Future<bool> setPhoto({required String name, required Stream<List<int>> bytes}) async {
    final ext = p.extension(name).replaceFirst('.', '').toLowerCase();
    if (!supportedImageExtensions.contains(ext)) return false;

    final dir = Directory(p.join((await _storageDir()).path, 'photos'));
    await dir.create(recursive: true);
    // New name every time, so the image cache never shows the old picture.
    final target = File(
      p.join(dir.path, 'dashboard_${DateTime.now().millisecondsSinceEpoch}.$ext'),
    );
    final sink = target.openWrite();
    try {
      await sink.addStream(bytes);
    } finally {
      await sink.close();
    }

    final old = _prefs.getString(_key);
    await _prefs.setString(_key, target.path);
    if (old != null && old != target.path) await _delete(old);
    notifyListeners();
    return true;
  }

  Future<void> remove() async {
    final old = _prefs.getString(_key);
    await _prefs.remove(_key);
    if (old != null) await _delete(old);
    notifyListeners();
  }

  Future<void> _delete(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
