import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:invoice_manager/repositories/entity_repository.dart';

import 'entity_builder_state.dart';

class EntityOneBuilder<T> extends StatefulWidget {
  final String entityId;
  final EntityRepository<T> repository;
  final Widget Function(BuildContext context, EntityBuilderState state, T? entity) builder;

  const EntityOneBuilder({
    super.key,
    required this.entityId,
    required this.repository,
    required this.builder,
  });

  @override
  State<EntityOneBuilder> createState() => _EntityOneBuilderState<T>();
}

class _EntityOneBuilderState<T> extends State<EntityOneBuilder<T>> {
  EntityBuilderState state = EntityBuilderState.done();
  T? entity;
  String? _loadedEntityId;

  @override
  void initState() {
    unawaited(reloadEntity());
    widget.repository.addListener(reloadEntity);
    super.initState();
  }

  @override
  void didUpdateWidget(EntityOneBuilder<T> oldWidget) {
    if (oldWidget.entityId != widget.entityId || oldWidget.repository != widget.repository) {
      unawaited(reloadEntity());
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    widget.repository.removeListener(reloadEntity);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, state, entity);
  }

  Future<void> reloadEntity() async {
    // Keep showing the previously loaded entity while reloading (e.g. after a
    // repository notification), so the panel doesn't flash a spinner. When the
    // requested entity itself changes, there is nothing valid to show, so reset.
    final isReloadingSameEntity =
        _loadedEntityId == widget.entityId && entity != null;
    if (!isReloadingSameEntity) {
      setState(() {
        state = EntityBuilderState.loading();
        entity = null;
      });
    }
    try {
      final loaded = await widget.repository.getById(widget.entityId);
      if (!mounted) return;
      _loadedEntityId = widget.entityId;
      setState(() {
        entity = loaded;
        state = EntityBuilderState.done();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        state = EntityBuilderState.failure(e);
      });
    }
  }
}
