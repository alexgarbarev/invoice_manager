import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_manager/common/settings_store.dart';
import 'package:invoice_manager/models/models.dart';
import 'package:invoice_manager/repositories/repositories.dart';
import 'package:invoice_manager/services/invoice_pdf_service.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
const _nativeChannel = MethodChannel('invoice_manager/native');

/// Desktop export writes straight into the configured invoice folder (or the
/// Downloads folder by default) and reveals the file in Finder. It must not
/// use the file_saver save dialog: on macOS that call hangs without ever
/// presenting the panel.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory documents;
  late Directory downloads;

  setUp(() {
    documents = Directory.systemTemp.createTempSync('documents');
    downloads = Directory.systemTemp.createTempSync('downloads');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, (call) async {
      switch (call.method) {
        case 'getApplicationDocumentsDirectory':
          return documents.path;
        case 'getDownloadsDirectory':
          return downloads.path;
      }
      return null;
    });
    settingsStore.invoicesFolder = null;
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, null);
    documents.deleteSync(recursive: true);
    downloads.deleteSync(recursive: true);
  });

  Future<(AppRepository, Invoice, List<MethodCall>)> seedAndWatchReveals()
      async {
    final repo = AppRepository(inMemory: true);
    await SeedDataRepository(repo).seed();
    final invoice = (await repo.invoices.getAll()).first;
    final reveals = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      reveals.add(call);
      return null;
    });
    return (repo, invoice, reveals);
  }

  test('desktop export writes to Downloads and reveals the file in Finder',
      () async {
    final (repo, invoice, reveals) = await seedAndWatchReveals();

    final savedTo = await InvoicePdfService.exportInvoicePdf(invoice, repo);

    expect(savedTo, '${downloads.path}/${invoice.displayId}.pdf');
    expect(File(savedTo).existsSync(), isTrue);
    expect(reveals, hasLength(1));
    expect(reveals.single.method, 'revealInFinder');
    expect((reveals.single.arguments as Map<Object?, Object?>)['path'], savedTo);
  });

  test('configured invoice folder wins over Downloads', () async {
    final custom = Directory.systemTemp.createTempSync('custom');
    addTearDown(() => custom.deleteSync(recursive: true));
    final (repo, invoice, reveals) = await seedAndWatchReveals();
    settingsStore.invoicesFolder = custom.path;

    final savedTo = await InvoicePdfService.exportInvoicePdf(invoice, repo);

    expect(savedTo, '${custom.path}/${invoice.displayId}.pdf');
    expect(File(savedTo).existsSync(), isTrue);
    expect(reveals, hasLength(1));
  });

  test('missing configured folder falls back to Downloads', () async {
    final (repo, invoice, _) = await seedAndWatchReveals();
    settingsStore.invoicesFolder = '/nonexistent/folder/xyz';

    final savedTo = await InvoicePdfService.exportInvoicePdf(invoice, repo);

    expect(savedTo, '${downloads.path}/${invoice.displayId}.pdf');
    expect(File(savedTo).existsSync(), isTrue);
  });

  test('settings store round-trips through the settings file', () async {
    settingsStore.invoicesFolder = downloads.path;
    await settingsStore.save();

    settingsStore.invoicesFolder = null;
    await settingsStore.load();

    expect(settingsStore.invoicesFolder, downloads.path);
  });
}
