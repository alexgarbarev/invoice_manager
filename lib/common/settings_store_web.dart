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
}

final SettingsStore settingsStore = SettingsStore();
