import 'dart:io';
import 'dart:convert';
import 'package:apilens/features/protobuf/application/proto_runtime.dart';
import 'package:apilens/features/protobuf/domain/protobuf_config.dart';
import 'package:apilens/features/request/models/request_model.dart';
import 'package:apilens/features/request/data/request_repository.dart';
import 'package:apilens/features/workgroup/application/workgroup_export_service.dart';
import 'package:apilens/features/workgroup/data/workgroup_repository.dart';
import 'package:apilens/features/workgroup/domain/models/workgroup_model.dart';
import 'package:apilens/features/workflow_editor/data/workflow_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import '../mocks.dart';

class Groups extends FakeWorkgroupRepository {
  final items = <WorkgroupModel>[
    WorkgroupModel(
        id: 'source',
        name: 'Source',
        type: WorkgroupType.requestCollection,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1))
  ];
  @override
  List<WorkgroupModel> getAll() => items;
  @override
  Future<WorkgroupModel?> getWorkgroup(String id) async =>
      items.where((g) => g.id == id).firstOrNull;
  @override
  Future<void> save(WorkgroupModel group) async => items.add(group);
}

void main() {
  test(
      'v2 schema references and bindings round-trip with group remapping; v1 remains readable',
      () async {
    final temp =
        await Directory.systemTemp.createTemp('apilens-proto-persistence');
    Hive.init(temp.path);
    final runtime = ProtoRuntime();
    await runtime.initialize();
    final groups = Groups();
    final requests = RequestRepository();
    await requests.init();
    final container = ProviderContainer(overrides: [
      protoRuntimeProvider.overrideWith((ref) => runtime),
      requestRepositoryProvider.overrideWithValue(requests),
      workgroupRepositoryProvider.overrideWithValue(groups),
      workflowRepositoryProvider.overrideWithValue(FakeWorkflowRepository()),
    ]);
    final hash = 'a' * 64;
    await runtime.saveImported([
      ProtoSchema(
          hash: hash,
          name: 'echo.pb',
          groupId: 'source',
          descriptorBase64: '',
          types: ['sample.v1.Echo'])
    ]);
    final request = RequestModel(
        id: 'proto',
        groupId: 'source',
        bodyType: RequestBodyType.protobuf,
        protobuf: ProtobufConfig(
            schemaHash: hash,
            requestType: 'sample.v1.Echo',
            successType: 'sample.v1.Echo'));
    await requests.save(request);
    final service = container.read(workgroupExportServiceProvider);
    final exported = await service.exportWorkgroup('source');
    final json = jsonDecode(exported);
    expect(json['schemaVersion'], 2);
    expect(json['protobufSchemas'].single['descriptorBase64'], isNull);
    await service.importWorkgroup(exported);
    final imported = requests.getAll().firstWhere((r) => r.id != 'proto');
    expect(imported.protobuf!.toJson(), request.protobuf!.toJson());
    expect(imported.groupId, isNot('source'));
    expect(
        runtime.schemas.where((s) => s.groupId == imported.groupId).single.hash,
        hash);
    expect(() => runtime.schema(hash, imported.groupId), throwsStateError,
        reason:
            'metadata-only import stays missing until descriptor is supplied');
    final before = groups.items.length;
    await expectLater(
        service.importWorkgroup(jsonEncode({
          ...json,
          'protobufSchemas': [
            {'hash': 'invalid'}
          ]
        })),
        throwsA(anything));
    expect(groups.items.length, before, reason: 'validation precedes writes');
    final v1 = {
      ...json,
      'schemaVersion': 1,
      'protobufSchemas': [],
      'requests': [const RequestModel(id: 'legacy').toJson()]
    };
    await service.importWorkgroup(jsonEncode(v1));
    expect(requests.getAll().where((r) => r.protobuf == null), isNotEmpty);
    final cleared = request.protobuf!.copyWith(clearSchema: true);
    expect(cleared.schemaHash, isNull);
    expect(cleared.requestType, isNull);
    expect(cleared.successType, isNull);
    container.dispose();
    await Hive.close();
    await temp.delete(recursive: true);
  });
}
