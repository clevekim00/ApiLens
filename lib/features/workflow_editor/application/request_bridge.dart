import '../../../core/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/network/request_header_builder.dart';
import '../../../core/services/navigation_provider.dart';
import '../../request/models/request_model.dart';
import '../../request/application/saved_request_controller.dart';
import '../../response/providers/response_provider.dart';
import '../domain/models/workflow_node.dart';

import '../domain/models/node_config.dart';
import 'workflow_editor_controller.dart';

extension RequestBridge on WorkflowEditorController {
  WorkflowNode appendRequest(RequestModel r,
      {Offset? at, String? bearer, Map<String, String>? extracts}) {
    final auto = RequestHeaderBuilder.buildAutoHeaders(r);
    final headers = <String, String>{
      if (auto.containsKey('Content-Type'))
        'Content-Type': auto['Content-Type']!,
      for (final h in r.headers)
        if (h.isEnabled && h.key.isNotEmpty) h.key: h.value,
    };
    if (r.authType == AuthType.bearer || bearer != null) {
      headers.removeWhere((k, v) => k.toLowerCase() == 'authorization');
      headers['Authorization'] =
          'Bearer ${bearer ?? r.authData?['token'] ?? ''}';
    } else if (r.authType == AuthType.apiKey &&
        r.authData?['key']?.isNotEmpty == true) {
      headers[r.authData!['key']!] = r.authData?['value'] ?? '';
    }
    final state = snapshot;
    final selected = state.selectedNodeIds.lastOrNull;
    final leaves = state.nodes.where((n) =>
        (n.type == 'start' || n.type == 'api') &&
        !state.edges.any((e) =>
            e.sourceNodeId == n.id &&
            (n.type == 'start' || e.sourcePort == 'success')));
    final from =
        leaves.where((n) => n.id == selected).firstOrNull ?? leaves.lastOrNull;
    final node = WorkflowNode(
        id: const Uuid().v4(),
        type: 'api',
        x: at?.dx ?? (from?.x ?? 80) + 224,
        y: at?.dy ?? from?.y ?? 240,
        data: {
          ...HttpNodeConfig(
                  url: r.url,
                  method: r.method,
                  headers: headers,
                  body: r.bodyType == RequestBodyType.none ? null : r.body)
              .toJson(),
          'name': r.name,
          'sourceRequestId': r.id,
          'query': [
            for (final q in r.params)
              if (q.isEnabled && q.key.isNotEmpty)
                {'key': q.key, 'value': q.value}
          ],
          if (extracts != null) 'extracts': extracts,
        });
    addNode(node);
    if (from != null) {
      addEdge(
          from.id,
          node.id,
          from.type == 'start' ? from.outputPortKeys.first : 'success',
          node.inputPortKeys.first);
    }
    selectNode(node.id);
    return node;
  }
}

bool canCopy(RequestModel r) =>
    r.url.trim().isNotEmpty &&
    r.bodyType != RequestBodyType.protobuf &&
    r.protobuf?.decodeResponse != true &&
    r.authType != AuthType.basic;

void addToWorkflow(BuildContext context, WidgetRef ref, RequestModel r,
    {Offset? at}) {
  if (!canCopy(r)) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            AppLocalizations.of(context).translate('extract_unsupported'))));
    return;
  }
  ref.read(workflowEditorProvider.notifier).appendRequest(r, at: at);
  ref.read(navigationProvider.notifier).setIndex(2);
  Scaffold.maybeOf(context)?.closeDrawer();
}

Future<void> extractField(
    BuildContext context, WidgetRef ref, String path, String label) async {
  final tr = AppLocalizations.of(context).translate;
  final source = ref.read(lastExecutedRequestProvider);
  if (source == null || !canCopy(source)) return;
  final options =
      ref.read(savedRequestControllerProvider).where(canCopy).toList();
  String? target;
  var alias = RegExp(r'^[a-zA-Z_]\w*$').hasMatch(label) ? label : 'value';
  final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) => AlertDialog(
                  title: Text(tr('extract_field')),
                  content: SizedBox(
                      width: 400,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(path),
                            const SizedBox(height: 10),
                            TextFormField(
                                initialValue: alias,
                                decoration: InputDecoration(
                                    labelText: tr('extract_name')),
                                onChanged: (v) =>
                                    refresh(() => alias = v.trim())),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: target,
                                decoration: InputDecoration(
                                    labelText: tr('extract_next')),
                                items: [
                                  DropdownMenuItem(
                                      value: null,
                                      child: Text(tr('extract_only'))),
                                  for (final r in options)
                                    DropdownMenuItem(
                                        value: r.id,
                                        child: Text('${r.method} · ${r.name}',
                                            overflow: TextOverflow.ellipsis))
                                ],
                                onChanged: (v) => refresh(() => target = v)),
                            const SizedBox(height: 12),
                            Text(tr('extract_explain')
                                .replaceAll('{ref}', '{{vars.$alias}}')),
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(tr('cancel'))),
                    FilledButton(
                        key: const Key('confirm_extract'),
                        onPressed: RegExp(r'^[a-zA-Z_]\w*$').hasMatch(alias)
                            ? () => Navigator.pop(ctx, true)
                            : null,
                        child: Text(tr('add_workflow')))
                  ])));
  if (!context.mounted || accepted != true) return;
  final editor = ref.read(workflowEditorProvider.notifier);
  editor.appendRequest(source, extracts: {alias: path});
  if (target != null) {
    editor.appendRequest(options.firstWhere((r) => r.id == target),
        bearer: '{{vars.$alias}}');
  }
  ref.read(navigationProvider.notifier).setIndex(2);
}
