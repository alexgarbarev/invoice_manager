// Diagnostic benchmark: measures per-keystroke build/layout cost while typing
// in the Settings modal (forms and search fields) vs. the main screen.
//
// Run: flutter test test/typing_perf_test.dart
// Results are printed and also written to .dart_tool/typing_perf_results.txt
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_manager/models/models.dart';
import 'package:invoice_manager/repositories/repositories.dart';
import 'package:invoice_manager/screens/home_screen.dart';
import 'package:invoice_manager/widgets/companies_management_modal.dart';
import 'package:invoice_manager/widgets/contract_management_modal.dart';
import 'package:invoice_manager/widgets/form_fields.dart';
import 'package:invoice_manager/widgets/text_multiline_field.dart';
import 'package:provider/provider.dart';

final _results = <String>[];
final _file = File('.dart_tool/typing_perf_results.txt');

void _record(String line) {
  _results.add(line);
  // ignore: avoid_print
  print('[PERF] $line');
  _file.writeAsStringSync('${_results.join('\n')}\n');
}

Future<AppRepository> _makeRepo({int companies = 0, int contracts = 0}) async {
  final repo = AppRepository(inMemory: true);
  await SeedDataRepository(repo).seed();
  final contractor = (await repo.contractors.getAll()).first;
  final company = (await repo.companies.getAll()).first;
  for (var i = 0; i < companies; i++) {
    await repo.companies.save(
      Company(
        id: 'perf-c-$i',
        name: 'Perf Company $i',
        abbr: 'PC$i',
        paymentWeeks: 3,
        updatedAt: DateTime(2024),
        companyInfo: 'Multi\nline info for company $i with some markdown text.',
      ),
    );
  }
  for (var i = 0; i < contracts; i++) {
    await repo.contracts.save(
      Contract(
        id: 'perf-k-$i',
        contractor: contractor,
        company: company,
        date: DateTime(2024, 1, 1).add(Duration(days: i)),
        fixed: false,
        defaultPrice: 100.0,
        showPeriod: true,
      ),
    );
  }
  return repo;
}

Future<void> _pumpApp(WidgetTester tester, AppRepository repo) async {
  // The settings dialog is fixed at 900x600; give the test viewport room so we
  // don't measure artificial overflow noise.
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Provider<AppRepository>.value(
      value: repo,
      child: MaterialApp(home: const HomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Types [chars] characters one at a time into [field] and returns
/// (meanMs, maxMs, totalMs) per character, measured around the full
/// text-update + frame pipeline (what the user perceives per keystroke).
Future<void> _measureTyping(
  WidgetTester tester,
  String scenario,
  Finder field,
  int chars,
) async {
  await tester.tap(field);
  await tester.pumpAndSettle();
  var total = 0.0;
  var max = 0.0;
  for (var i = 1; i <= chars; i++) {
    final sw = Stopwatch()..start();
    await tester.enterText(field, 'x' * i);
    sw.stop();
    final ms = sw.elapsedMicroseconds / 1000.0;
    total += ms;
    if (ms > max) max = ms;
  }
  _record(
    '$scenario | chars=$chars | mean=${(total / chars).toStringAsFixed(2)}ms '
    '| max=${max.toStringAsFixed(2)}ms | total=${total.toStringAsFixed(1)}ms',
  );
}

Finder _companyNameField() => find.byWidgetPredicate(
  (w) => w is StringTextField && w.label == 'Company Name',
);

Finder _companiesSearch() => find.descendant(
  of: find.byType(CompaniesManagementModal),
  matching: find.byType(CupertinoSearchTextField),
);

Finder _contractsSearch() => find.descendant(
  of: find.byType(ContractManagementModal),
  matching: find.byType(CupertinoSearchTextField),
);

Finder _qtyLabelField() => find.byWidgetPredicate(
  (w) => w is StringTextField && w.label.startsWith('Quantity Column Label'),
);

Future<void> _openSettingsAndGo(
  WidgetTester tester,
  String tab,
  Finder row,
) async {
  final sw = Stopwatch()..start();
  await tester.tap(find.byIcon(Icons.settings));
  await tester.pumpAndSettle();
  _record('open settings dialog (tab=$tab) | settle=${sw.elapsedMicroseconds / 1000.0}ms');
  await tester.tap(find.text(tab));
  await tester.pumpAndSettle();
  await tester.tap(row.first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    _file.writeAsStringSync('');
  });

  testWidgets('PERF: settings dialog opening cost', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    final sw = Stopwatch()..start();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    _record('open Settings dialog (empty dataset) | '
        '${sw.elapsedMicroseconds / 1000.0}ms');
  });

  testWidgets('PERF: companies tab - form field typing, N=1', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Lorem Ipsum Inc'));
    await _measureTyping(tester, 'Companies tab | form "Company Name" | N=1', _companyNameField(), 30);
  });

  testWidgets('PERF: companies tab - form field typing, N=201', (tester) async {
    final repo = await _makeRepo(companies: 200);
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Lorem Ipsum Inc'));
    await _measureTyping(tester, 'Companies tab | form "Company Name" | N=201', _companyNameField(), 30);
  });

  testWidgets('PERF: companies tab - search field typing, N=1', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Lorem Ipsum Inc'));
    await _measureTyping(tester, 'Companies tab | search field | N=1', _companiesSearch(), 15);
  });

  testWidgets('PERF: companies tab - search field typing, N=201', (tester) async {
    final repo = await _makeRepo(companies: 200);
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Lorem Ipsum Inc'));
    await _measureTyping(tester, 'Companies tab | search field | N=201', _companiesSearch(), 15);
  });

  testWidgets('PERF: contracts tab - search field typing, N=2', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Contracts', find.text('JD-LI at 15 Mar 2024'));
    await _measureTyping(tester, 'Contracts tab | search field | N=2', _contractsSearch(), 15);
  });

  testWidgets('PERF: contracts tab - search field typing, N=202', (tester) async {
    final repo = await _makeRepo(contracts: 200);
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Contracts', find.text('JD-LI at 15 Mar 2024'));
    await _measureTyping(tester, 'Contracts tab | search field | N=202', _contractsSearch(), 15);
  });

  testWidgets('PERF: contracts tab - heavy form (Customize Labels) typing, N=2', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Contracts', find.text('JD-LI at 15 Mar 2024'));
    await tester.tap(
      find.ancestor(
        of: find.text('Customize Labels'),
        matching: find.byType(SwitchListTile),
      ),
    );
    await tester.pumpAndSettle();
    await _measureTyping(tester, 'Contracts tab | form "Qty Label" (customization expanded) | N=2', _qtyLabelField(), 20);
  });

  testWidgets('PERF: main screen - invoice search field typing (reference), N=2', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    await _measureTyping(
      tester,
      'Main screen | invoice search field | N=2',
      find.byType(CupertinoSearchTextField),
      15,
    );
  });

  testWidgets('PERF: companies tab - markdown field typing, small content', (tester) async {
    final repo = await _makeRepo();
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Lorem Ipsum Inc'));
    await _measureTyping(
      tester,
      'Companies tab | markdown field | small content',
      _companyInfoField(),
      20,
    );
  });

  testWidgets('PERF: companies tab - markdown field typing, ~6KB content', (tester) async {
    final bigInfo = List.generate(200, (i) => 'Line $i of a long markdown document with **bold** text.').join('\n');
    final repo = await _makeRepo();
    await repo.companies.save(
      Company(
        id: 'big-info',
        name: 'Big Info Co',
        abbr: 'BI',
        paymentWeeks: 3,
        updatedAt: DateTime(2024),
        companyInfo: bigInfo,
      ),
    );
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Big Info Co'));
    await _measureTyping(
      tester,
      'Companies tab | markdown field | ~6KB content',
      _companyInfoField(),
      20,
    );
  });
  testWidgets('PERF: save cascade - contracts tab save with N=202 (N+1 reloads)', (tester) async {
    final repo = await _makeRepo(contracts: 200);
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Contracts', find.text('JD-LI at 15 Mar 2024'));
    final sw = Stopwatch()..start();
    await tester.tap(
      find.descendant(of: find.byType(ContractManagementModal), matching: find.text('Save')),
    );
    await tester.pumpAndSettle();
    _record('contracts tab | Save -> all lists reload | '
        '${sw.elapsedMicroseconds / 1000.0}ms (N=202)');
  });

  testWidgets('PERF: save cascade - companies tab save with N=201', (tester) async {
    final repo = await _makeRepo(companies: 200);
    await _pumpApp(tester, repo);
    await _openSettingsAndGo(tester, 'Companies', find.text('Lorem Ipsum Inc'));
    final sw = Stopwatch()..start();
    await tester.tap(
      find.descendant(of: find.byType(CompaniesManagementModal), matching: find.text('Save')),
    );
    await tester.pumpAndSettle();
    _record('companies tab | Save -> all lists reload | '
        '${sw.elapsedMicroseconds / 1000.0}ms (N=201)');
  });
}

Finder _companyInfoField() => find.byWidgetPredicate(
  (w) => w is TextMultilineField && w.label == 'Company Info (Markdown)',
);
