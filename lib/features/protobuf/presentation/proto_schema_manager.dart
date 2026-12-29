import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/proto_runtime.dart';
import '../../request/application/saved_request_controller.dart';
import '../../request/providers/request_provider.dart';

Future<void> showProtoSchemas(
        BuildContext context, String groupId) =>
    showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Workgroup · Schemas'),
                content: SizedBox(
                    width: 640,
                    height: 420,
                    child: _SchemaList(groupId: groupId)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('닫기'))
                ]));

class _SchemaList extends ConsumerWidget {
  final String groupId;
  const _SchemaList({required this.groupId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runtime = ref.watch(protoRuntimeProvider);
    final schemas = runtime.schemas.where((s) => s.groupId == groupId).toList();
    final saved = ref.watch(savedRequestControllerProvider);
    final current = ref.watch(requestNotifierProvider);
    if (schemas.isEmpty) {
      return const Center(child: Text('스키마가 없습니다. Workbench의 불러오기를 사용하세요.'));
    }
    return ListView(
        children: schemas.map((schema) {
      final requests = saved
          .where((r) =>
              r.groupId == groupId &&
              (r.protobuf?.schemaHash == schema.hash ||
                  r.protobuf?.responseSchemaHash == schema.hash))
          .toList();
      final editing = current.groupId == groupId &&
          (current.protobuf?.schemaHash == schema.hash ||
              current.protobuf?.responseSchemaHash == schema.hash);
      return ExpansionTile(
          title: Text(schema.name),
          subtitle: Text(
              '${schema.hash.substring(0, 12)} · ${schema.types.length} types · 참조 ${requests.length}개${schema.descriptorBase64.isEmpty ? " · 파일 누락" : ""}'),
          trailing: IconButton(
              tooltip: requests.isNotEmpty || editing
                  ? '참조 요청의 연결을 해제한 후 삭제하세요'
                  : '스키마 삭제',
              onPressed: requests.isNotEmpty || editing
                  ? null
                  : () async {
                      final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                                  title: const Text('저장된 스키마 삭제'),
                                  content: Text(
                                      '${schema.name}을 삭제할까요? 과거 히스토리는 재실행 시 descriptor를 다시 연결해야 할 수 있습니다.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('취소')),
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('삭제'))
                                  ]));
                      if (confirmed == true) {
                        await runtime.deleteSchema(schema.hash, groupId);
                      }
                    },
              icon: const Icon(Icons.delete_outline)),
          children: [
            for (final name in schema.types)
              ListTile(dense: true, title: SelectableText(name)),
            for (final r in requests)
              ListTile(
                  dense: true,
                  leading: const Icon(Icons.link),
                  title: Text(r.name))
          ]);
    }).toList());
  }
}
