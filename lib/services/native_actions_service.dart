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

  /// Opens an email draft for the PDF at [path] with the given subject/body.
  /// Returns null when the mail app's own composer was opened; otherwise a
  /// fallback reason (mailto: cannot carry attachments, so the user has to
  /// attach the PDF manually).
  static Future<String?> composeEmail({
    required String path,
    required String subject,
    required String body,
  }) async {
    return _channel.invokeMethod<String>('composeEmail', {
      'path': path,
      'subject': subject,
      'body': body,
    });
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
