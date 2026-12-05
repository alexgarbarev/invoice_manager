import 'package:intl/intl.dart';

import '../models/models.dart';

/// User-editable email template: placeholder rendering and the variable
/// legend shown in Settings.
class EmailTemplate {
  static final DateFormat dateFormat = DateFormat('dd MMM yyyy');

  /// (placeholder, description) pairs for the settings legend.
  static const List<(String, String)> variables = [
    ('{{invoiceId}}', 'invoice number, e.g. AG-MZ-20261130'),
    ('{{date}}', 'invoice date'),
    ('{{dueDate}}', 'payment due date'),
    ('{{total}}', 'invoice total'),
    (
      '{{period}}',
      'distinct periods of the invoice lines, comma-separated; '
          'empty when no line carries a period',
    ),
    ('{{contractor}}', 'contractor full name'),
    ('{{company}}', 'company name'),
  ];

  /// Unique, meaningful line periods: blank/whitespace-only and "-" values
  /// are dropped and duplicates collapse, so repeated periods do not bloat
  /// the list; empty only when no line carries a usable period.
  static String periodValue(List<InvoiceItem> items) {
    final periods = <String>[];
    for (final item in items) {
      final period = item.period?.trim() ?? '';
      if (period.isEmpty || period == '-' || periods.contains(period)) {
        continue;
      }
      periods.add(period);
    }
    return periods.join(', ');
  }

  static Map<String, String> variablesFor(Invoice invoice) {
    return {
      'invoiceId': invoice.displayId,
      'date': dateFormat.format(invoice.date),
      'dueDate': dateFormat.format(invoice.dueDate),
      'total': invoice.totalAmount.toStringAsFixed(2),
      'period': periodValue(invoice.items),
      'contractor': invoice.contract.contractor.fullName,
      'company': invoice.contract.company.name,
    };
  }

  /// Replaces {{key}} placeholders; unknown placeholders stay as-is.
  static String render(String template, Map<String, String> values) {
    var result = template;
    for (final entry in values.entries) {
      result = result.replaceAll('{{${entry.key}}}', entry.value);
    }
    return result;
  }
}
