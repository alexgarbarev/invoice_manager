/// Web stand-in for the desktop [InvoiceBookmarks]: the web build has no
/// sandbox, and the secure-bookmarks plugin imports dart:io, so it is never
/// compiled for web.
class InvoiceBookmarks {
  static Future<void> restoreAccess() async {}

  static Future<void> grant(String path) async {}

  static Future<void> revoke() async {}
}
