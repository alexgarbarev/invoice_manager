import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_manager/models/models.dart';
import 'package:invoice_manager/repositories/repositories.dart';
import 'package:invoice_manager/services/email_template.dart';
import 'package:invoice_manager/services/native_actions_service.dart';

InvoiceItem _item(String? period) => InvoiceItem(
  id: InvoiceItem.idGenerator.next(),
  description: 'x',
  quantity: 1,
  price: 1,
  period: period,
);

void main() {
  test('parseRecipients splits lists and keeps display names', () {
    expect(NativeActionsService.parseRecipients('a@x.com'), [
      {'name': '', 'address': 'a@x.com'},
    ]);
    expect(NativeActionsService.parseRecipients('a@x.com, b@y.com; c@z.com'), [
      {'name': '', 'address': 'a@x.com'},
      {'name': '', 'address': 'b@y.com'},
      {'name': '', 'address': 'c@z.com'},
    ]);
    expect(
      NativeActionsService.parseRecipients('John Doe <john@x.com>, plain@y.com'),
      [
        {'name': 'John Doe', 'address': 'john@x.com'},
        {'name': '', 'address': 'plain@y.com'},
      ],
    );
    expect(NativeActionsService.parseRecipients('  , ,a@x.com ; '), [
      {'name': '', 'address': 'a@x.com'},
    ]);
    expect(NativeActionsService.parseRecipients(''), isEmpty);
  });

  test('periodValue deduplicates, drops blanks and dashes', () {
    // A repeated period collapses into one entry, not zero.
    expect(
      EmailTemplate.periodValue([_item('November 2026'), _item('November 2026')]),
      'November 2026',
    );
    // Blanks, whitespace-only, null and "-" carry no period.
    expect(EmailTemplate.periodValue([_item('  '), _item('-'), _item(null)]), '');
    expect(
      EmailTemplate.periodValue([
        _item('August 2026'),
        _item('August 2026'),
        _item('September 2026'),
        _item('-'),
      ]),
      'August 2026, September 2026',
    );
  });

  test('every variable interpolates into the template', () {
    final invoice = Invoice(
      id: 'INV-1',
      contract: Contract(
        id: 'k1',
        contractor: Contractor(id: 'c1', abbr: 'JD', fullName: 'John Doe'),
        company: Company(
          id: 'co1',
          name: 'ACME Ltd',
          abbr: 'AC',
          updatedAt: DateTime(2026),
        ),
        date: DateTime(2026, 8, 1),
        fixed: false,
        showPeriod: true,
      ),
      date: DateTime(2026, 8, 31),
      dueDate: DateTime(2026, 9, 21),
      items: [_item('August 2026'), _item('September 2026')],
      status: InvoiceStatus.draft,
    );

    final rendered = EmailTemplate.render(
      '{{invoiceId}}|{{date}}|{{dueDate}}|{{total}}|{{period}}|'
          '{{contractor}}|{{company}}',
      EmailTemplate.variablesFor(invoice),
    );

    // {{invoiceId}} is the human-readable display id
    // (contractor abbr - company abbr - yyyymmdd), not the internal id.
    expect(
      rendered,
      'JD-AC-20260831|31 Aug 2026|21 Sep 2026|2.00|'
          'August 2026, September 2026|John Doe|ACME Ltd',
    );
  });
  test('render replaces known placeholders and keeps unknown ones', () {
    final rendered = EmailTemplate.render(
      'Invoice {{invoiceId}} due {{dueDate}}; {{unknown}} stays',
      {'invoiceId': 'AG-MZ-20261130', 'dueDate': '21 December 2026'},
    );
    expect(
      rendered,
      'Invoice AG-MZ-20261130 due 21 December 2026; {{unknown}} stays',
    );
  });

  test('every legend placeholder resolves against a real invoice', () async {
    final repo = AppRepository(inMemory: true);
    await SeedDataRepository(repo).seed();
    final invoice = (await repo.invoices.getAll()).first;
    final vars = EmailTemplate.variablesFor(invoice);

    for (final (placeholder, _) in EmailTemplate.variables) {
      expect(
        EmailTemplate.render(placeholder, vars),
        isNot(placeholder),
        reason: '$placeholder should be replaced',
      );
    }
    expect(vars['invoiceId'], isNotEmpty);
  });
}
