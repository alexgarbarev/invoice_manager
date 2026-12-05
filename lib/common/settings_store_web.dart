/// Web stand-in for the desktop [SettingsStore]: the web build has no
/// filesystem, and invoice export there goes through the browser download
/// anyway, so there is nothing to persist.
class SettingsStore {
  Map<String, Object?> _data = <String, Object?>{};

  Future<void> load() async {}

  Future<void> save() async {}

  String? get invoicesFolder => _data['invoicesFolder'] as String?;

  set invoicesFolder(String? path) {
    if (path == null || path.isEmpty) {
      _data.remove('invoicesFolder');
    } else {
      _data['invoicesFolder'] = path;
    }
  }

  String? get invoicesFolderBookmark =>
      _data['invoicesFolderBookmark'] as String?;

  set invoicesFolderBookmark(String? value) {
    if (value == null || value.isEmpty) {
      _data.remove('invoicesFolderBookmark');
    } else {
      _data['invoicesFolderBookmark'] = value;
    }
  }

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
}

final SettingsStore settingsStore = SettingsStore();
