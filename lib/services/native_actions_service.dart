import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Native macOS integrations that Flutter plugins do not cover:
/// revealing a file in Finder and the save-file dialog.
///
/// The save dialog lives here (instead of a plugin) because the plugin-based
/// save dialogs hang on macOS without ever presenting the panel.
class NativeActionsService {
  static const MethodChannel _channel = MethodChannel('invoice_manager/native');

  /// Points Finder at [path]. Purely a convenience: never fails an export.
  static Future<void> revealInFinder(String path) async {
    try {
      await _channel.invokeMethod<void>('revealInFinder', {'path': path});
    } catch (_) {
      // Ignore: revealing must not break a successful export.
    }
  }

  /// Shows the native save dialog and writes [bytes] to the chosen location.
  /// Returns the saved path, or null when the user cancels.
  static Future<String?> saveFile({
    required String name,
    required Uint8List bytes,
  }) async {
    final path = await _channel.invokeMethod<String>('saveFile', {
      'name': name,
      'bytes': bytes,
    });
    return path;
  }
}
