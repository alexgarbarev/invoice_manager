import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_manager/common/invoice_bookmarks.dart';
import 'package:invoice_manager/common/settings_store.dart';

const _bookmarksChannel =
    MethodChannel('codeux.design/macos_secure_bookmarks');
const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory documents;
  final calls = <MethodCall>[];

  setUp(() {
    documents = Directory.systemTemp.createTempSync('documents');
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, (call) async {
      return documents.path;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bookmarksChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'bookmarkData':
          return 'BOOKMARK64';
        case 'URLByResolvingBookmarkData':
          return '/restored/folder';
        case 'startAccessingSecurityScopedResource':
          return true;
      }
      return null;
    });
    settingsStore.invoicesFolder = null;
    settingsStore.invoicesFolderBookmark = null;
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bookmarksChannel, null);
    documents.deleteSync(recursive: true);
  });

  test('grant stores the folder and its security-scoped bookmark', () async {
    await InvoiceBookmarks.grant('/some/folder');

    expect(settingsStore.invoicesFolder, '/some/folder');
    expect(settingsStore.invoicesFolderBookmark, 'BOOKMARK64');
    expect(calls.single.method, 'bookmarkData');
    expect(File('${documents.path}/settings.json').existsSync(), isTrue);
  });

  test('restoreAccess resolves and starts accessing the saved bookmark',
      () async {
    await InvoiceBookmarks.grant('/some/folder');
    calls.clear();

    await InvoiceBookmarks.restoreAccess();

    expect(calls.map((call) => call.method), [
      'URLByResolvingBookmarkData',
      'startAccessingSecurityScopedResource',
    ]);
  });

  test('revoke clears folder and bookmark', () async {
    await InvoiceBookmarks.grant('/some/folder');

    await InvoiceBookmarks.revoke();

    expect(settingsStore.invoicesFolder, isNull);
    expect(settingsStore.invoicesFolderBookmark, isNull);
  });
}
