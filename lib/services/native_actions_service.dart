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
  /// Splits a raw recipients string into {name, address} pairs.
  ///
  /// Separators: comma or semicolon. A token may carry a display name in
  /// `Name <email@addr>` form; Mail then shows the name instead of the raw
  /// address (recipients set via AppleScript never go through Mail's
  /// autocomplete, so address-book names cannot be resolved automatically).
  static List<Map<String, String>> parseRecipients(String raw) {
    final result = <Map<String, String>>[];
    final pattern = RegExp(r'^(.*?)\s*<([^>]+)>$');
    for (final part in raw.split(RegExp('[,;]'))) {
      final token = part.trim();
      if (token.isEmpty) {
        continue;
      }
      final match = pattern.firstMatch(token);
      if (match != null) {
        result.add({
          'name': match.group(1)!.trim(),
          'address': match.group(2)!.trim(),
        });
      } else {
        result.add({'name': '', 'address': token});
      }
    }
    return result;
  }

  static Future<String?> composeEmail({
    required String path,
    required String subject,
    required String body,
    String from = '',
    String to = '',
    String cc = '',
  }) async {
    return _channel.invokeMethod<String>('composeEmail', {
      'path': path,
      'subject': subject,
      'body': body,
      'from': from,
      'to': parseRecipients(to),
      'cc': parseRecipients(cc),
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
