import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_manager/database/app_database.dart';
import 'package:invoice_manager/services/backup_service.dart';

Uint8List _zip(Map<String, String> files) {
  final archive = Archive();
  for (final entry in files.entries) {
    final bytes = utf8.encode(entry.value);
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive) as Uint8List;
}

void main() {
  test('imports invoice items whose numbers are encoded as int literals',
      () async {
    final db = AppDatabase.inMemory();
    final service = BackupService(db);

    final zip = _zip({
      'invoices/INV-1.json': jsonEncode({
        'id': 'INV-1',
        'date': '2026-08-31T00:00:00.000',
        'due_date': '2026-09-21T00:00:00.000',
        'status': 2,
      }),
      // Whole numbers arrive from sqlite INTEGER columns / older backups as
      // int literals; `as double` used to throw and silently drop the item.
      'invoice_items/II-1.json': jsonEncode({
        'id': 'II-1',
        'invoice_id': 'INV-1',
        'description': 'Fixed fee',
        'quantity': 1,
        'price': 0,
        'amount': 6000,
      }),
      'invoice_items/II-2.json': jsonEncode({
        'id': 'II-2',
        'invoice_id': 'INV-1',
        'description': 'Hourly',
        'quantity': 2.5,
        'price': 95.5,
      }),
    });

    final summary = await service.importData(zip);

    expect(summary.errors, 0);
    expect(summary.invoices, 1);
    expect(summary.items, 2);

    final items = await db.select(db.dbInvoiceItems).get();
    expect(items.length, 2);
    final fixed = items.firstWhere((i) => i.id == 'II-1');
    expect(fixed.price, 0.0);
    expect(fixed.amount, 6000.0);
    final hourly = items.firstWhere((i) => i.id == 'II-2');
    expect(hourly.quantity, 2.5);
    expect(hourly.amount, isNull);
  });
}
