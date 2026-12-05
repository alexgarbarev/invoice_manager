import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// App-level settings persisted as a small JSON file next to the database.
///
/// Desktop only; the web build compiles against `settings_store_web.dart`.
class SettingsStore {
  static const String _fileName = 'settings.json';

  Map<String, Object?> _data = <String, Object?>{};

  /// Reads the settings file; a missing or broken file means defaults.
  Future<void> load() async {
    final file = await _settingsFile();
    if (!await file.exists()) {
      return;
    }
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, Object?>) {
        _data = decoded;
      }
    } catch (_) {
      // Corrupt file: keep defaults instead of failing startup.
    }
  }

  Future<void> save() async {
    final file = await _settingsFile();
    await file.writeAsString(jsonEncode(_data));
  }

  /// Folder exported invoices go to; null means the system Downloads folder.
  String? get invoicesFolder => _data['invoicesFolder'] as String?;

  set invoicesFolder(String? path) {
    if (path == null || path.isEmpty) {
      _data.remove('invoicesFolder');
    } else {
      _data['invoicesFolder'] = path;
    }
  }

  /// Security-scoped bookmark (base64) for [invoicesFolder], so sandboxed
  /// access survives app restarts; null removes the saved access.
  String? get invoicesFolderBookmark =>
      _data['invoicesFolderBookmark'] as String?;

  set invoicesFolderBookmark(String? value) {
    if (value == null || value.isEmpty) {
      _data.remove('invoicesFolderBookmark');
    } else {
      _data['invoicesFolderBookmark'] = value;
    }
  }

  /// Email draft recipients and template (macOS email composer).
  String? get emailFrom => _data['emailFrom'] as String?;
  String? get emailTo => _data['emailTo'] as String?;
  String? get emailCc => _data['emailCc'] as String?;
  String? get emailSubject => _data['emailSubject'] as String?;
  String? get emailBody => _data['emailBody'] as String?;

  set emailFrom(String? value) => _setString('emailFrom', value);
  set emailTo(String? value) => _setString('emailTo', value);
  set emailCc(String? value) => _setString('emailCc', value);
  set emailSubject(String? value) => _setString('emailSubject', value);
  set emailBody(String? value) => _setString('emailBody', value);

  void _setString(String key, String? value) {
    if (value == null || value.isEmpty) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  Future<File> _settingsFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }
}

final SettingsStore settingsStore = SettingsStore();
