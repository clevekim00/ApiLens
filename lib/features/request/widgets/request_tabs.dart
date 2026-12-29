import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../response/providers/response_provider.dart';
import '../../workgroup/application/workgroup_controller.dart';
import '../application/saved_request_controller.dart';
import '../models/request_model.dart';
import '../providers/request_provider.dart';

Future<void> saveDraft(BuildContext context, WidgetRef ref,
    {bool asCopy = false}) async {
  final tr = AppLocalizations.of(context).translate;
  final draft = ref.read(requestNotifierProvider);
  var next = draft;
  if (asCopy ||
      !ref.read(savedRequestControllerProvider).any((r) => r.id == draft.id)) {
    final groups = ref.read(workgroupControllerProvider);
    var name = asCopy ? '${draft.name} (2)' : draft.name;
    var group = groups.any((g) => g.id == draft.groupId)
        ? draft.groupId
        : 'no-workgroup';
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, refresh) => AlertDialog(
                    title: Text(tr(asCopy ? 'save_as' : 'save')),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextFormField(
                          key: const Key('draft_name'),
                          initialValue: name,
                          autofocus: true,
                          decoration:
                              InputDecoration(labelText: tr('request_name')),
                          onChanged: (v) => refresh(() => name = v),
                          onFieldSubmitted: (_) {
                            if (name.trim().isNotEmpty) {
                              Navigator.pop(ctx, true);
                            }
                          }),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                          initialValue: group,
                          isExpanded: true,
                          items: [
                            for (final g in groups)
                              DropdownMenuItem(
                                  value: g.id,
                                  child: Text(g.name,
                                      overflow: TextOverflow.ellipsis))
                          ],
                          onChanged: (v) => group = v),
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(tr('cancel'))),
                      FilledButton(
                          key: const Key('confirm_save'),
                          onPressed: name.trim().isEmpty
                              ? null
                              : () => Navigator.pop(ctx, true),
                          child: Text(tr('save')))
                    ])));
    if (confirmed != true || !context.mounted) return;
    next = draft.copyWith(
        name: name.trim(),
        groupId: group,
        id: asCopy ? const Uuid().v4() : draft.id);
  }
  try {
    final editor = ref.read(requestNotifierProvider.notifier);
    await ref.read(savedRequestControllerProvider.notifier).saveRequest(next);
    if (!context.mounted) return;
    editor.saved(draft, next);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text('${tr('saved')} · ${next.name}'),
          duration: const Duration(seconds: 1)));
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${tr('unsaved')} · $e')));
    }
  }
}

Future<void> closeDraft(
    BuildContext context, WidgetRef ref, RequestModel draft) async {
  final editor = ref.read(requestNotifierProvider.notifier);
  final tr = AppLocalizations.of(context).translate;
  if (editor.dirty(draft)) {
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text(draft.name),
                content: Text(tr('discard_prompt')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(tr('discard')))
                ]));
    if (ok != true || !context.mounted) return;
  }
  ref.read(responseNotifierProvider.notifier).forget(draft.id);
  editor.close(draft.id);
}

class RequestTabs extends ConsumerStatefulWidget {
  const RequestTabs({super.key});
  @override
  ConsumerState<RequestTabs> createState() => _RequestTabsState();
}

class _RequestTabsState extends ConsumerState<RequestTabs> {
  final active = GlobalKey();
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (active.currentContext != null) {
        Scrollable.ensureVisible(active.currentContext!, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(requestNotifierProvider);
    ref.listen(requestNotifierProvider.select((r) => r.id), (_, __) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (active.currentContext != null) {
          Scrollable.ensureVisible(active.currentContext!, alignment: 0.5);
        }
      });
    });
    final editor = ref.read(requestNotifierProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final tr = AppLocalizations.of(context).translate;
    return SizedBox(
        height: 42,
        child: Row(children: [
          Expanded(
              child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final r in editor.tabs)
                      Material(
                          key: r.id == current.id ? active : ValueKey(r.id),
                          color: r.id == current.id
                              ? scheme.primary.withValues(alpha: 0.09)
                              : Colors.transparent,
                          child: Row(children: [
                            InkWell(
                                onTap: () => editor.open(r),
                                child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10),
                                    height: 40,
                                    alignment: Alignment.centerLeft,
                                    constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.sizeOf(context).width <
                                                    540
                                                ? 122
                                                : 190),
                                    child: Text(
                                        "${editor.dirty(r) ? '● ' : ''}${r.name}",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: r.id == current.id
                                                ? scheme.primary
                                                : scheme.onSurface)))),
                            IconButton(
                                tooltip: "${tr('close')} · ${r.name}",
                                icon: const Icon(Icons.close, size: 15),
                                onPressed: () => closeDraft(context, ref, r))
                          ]))
                  ]))),
          IconButton(
              key: const Key('new_http'),
              tooltip: "${tr('new')} HTTP",
              icon: const Icon(Icons.add, size: 19),
              onPressed: editor.resetForNewRequest),
          TextButton.icon(
              key: const Key('save_http'),
              icon: const Icon(Icons.save_outlined, size: 17),
              label: Text(tr('save')),
              onPressed: () => saveDraft(context, ref)),
        ]));
  }
}
