import 'dart:io';

import 'package:flutter_secure_bookmarks/flutter_secure_bookmarks.dart';

import 'settings_store.dart';

/// Keeps sandboxed security-scoped access to the user-configured invoice
/// folder alive across launches.
class InvoiceBookmarks {
  static final SecureBookmarks _bookmarks = SecureBookmarks();

  /// Restores access to the saved folder at startup. Failures stay silent:
  /// the export then falls back to Downloads or surfaces a visible error.
  static Future<void> restoreAccess() async {
    final bookmark = settingsStore.invoicesFolderBookmark;
    if (settingsStore.invoicesFolder == null || bookmark == null) {
      return;
    }
    try {
      final directory =
          await _bookmarks.resolveBookmark(bookmark, isDirectory: true);
      await _bookmarks.startAccessingSecurityScopedResource(directory);
    } catch (_) {
      // Bookmark stale or folder gone; nothing to restore.
    }
  }

  /// Remembers a freshly picked [path], which the file picker already
  /// granted access to for the current session.
  static Future<void> grant(String path) async {
    try {
      settingsStore.invoicesFolderBookmark =
          await _bookmarks.bookmark(Directory(path));
    } catch (_) {
      settingsStore.invoicesFolderBookmark = null;
    }
    settingsStore.invoicesFolder = path;
    await settingsStore.save();
  }

  static Future<void> revoke() async {
    settingsStore.invoicesFolder = null;
    settingsStore.invoicesFolderBookmark = null;
    await settingsStore.save();
  }
}
