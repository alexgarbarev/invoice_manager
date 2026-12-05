import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_manager/repositories/entity_repository.dart';
import 'package:invoice_manager/widgets/builders/entity_one_builder.dart';

class _FakeRepo extends ChangeNotifier implements EntityRepository<String> {
  final Map<String, String> data = {'a': 'Invoice A', 'b': 'Invoice B'};

  /// Ids whose load stays pending until the test releases them.
  final Set<String> gated = {};
  final Map<String, Completer<String?>> _pending = {};

  @override
  Future<List<String>> getAll() async => data.values.toList();

  @override
  Future<String?> getById(String id) async {
    if (gated.contains(id)) {
      return _pending.putIfAbsent(id, () => Completer<String?>()).future;
    }
    return data[id];
  }

  void release(String id, String? value) {
    gated.remove(id);
    _pending.remove(id)?.complete(value);
    notifyListeners();
  }

  @override
  Future<void> save(String entity) async {}

  @override
  Future<void> delete(String id) async {}
}

class _Picker extends StatefulWidget {
  const _Picker({required this.repo});

  final _FakeRepo repo;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String id = 'a';

  void select(String next) => setState(() => id = next);

  @override
  Widget build(BuildContext context) {
    return EntityOneBuilder<String>(
      entityId: id,
      repository: widget.repo,
      builder: (context, state, data) => Text(
        state.isFailed
            ? 'ERR'
            : state.isDone
                ? 'CONTENT:${data ?? 'null'}'
                : 'SPINNER',
      ),
    );
  }
}

void main() {
  testWidgets('first load shows a spinner until data arrives', (tester) async {
    final repo = _FakeRepo()..gated.add('a');
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: _Picker(repo: repo))),
    );
    await tester.pump();
    expect(find.text('SPINNER'), findsOneWidget);

    repo.release('a', 'Invoice A');
    await tester.pumpAndSettle();
    expect(find.text('CONTENT:Invoice A'), findsOneWidget);
  });

  testWidgets('switching entity keeps the old content until the new one loads',
      (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: _Picker(repo: repo))),
    );
    await tester.pumpAndSettle();
    expect(find.text('CONTENT:Invoice A'), findsOneWidget);

    // Block the load of 'b' so we can observe the intermediate frame.
    repo.gated.add('b');
    tester.state<_PickerState>(find.byType(_Picker)).select('b');
    await tester.pump();

    // The old invoice stays on screen while 'b' loads: no spinner flash.
    expect(find.text('CONTENT:Invoice A'), findsOneWidget);
    expect(find.text('SPINNER'), findsNothing);

    repo.release('b', 'Invoice B');
    await tester.pumpAndSettle();
    expect(find.text('CONTENT:Invoice B'), findsOneWidget);
  });
}
