import 'dart:async';
import 'package:apilens/core/network/api_service.dart';
import 'package:apilens/core/network/models/response_model.dart';
import 'package:apilens/features/execution/application/execution_engine.dart';
import 'package:apilens/features/history/providers/history_provider.dart';
import 'package:apilens/features/history/models/history_item.dart';
import 'package:apilens/features/request/models/request_model.dart';
import 'package:apilens/features/request/models/key_value_item.dart';
import 'package:apilens/features/request/providers/request_provider.dart';
import 'package:apilens/features/response/providers/response_provider.dart';
import 'package:apilens/features/workflow_editor/application/request_bridge.dart';
import 'package:apilens/features/workflow_editor/application/workflow_editor_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Service extends Fake implements ApiService {
  final pending = Completer<ResponseModel>();
  @override
  Future<ResponseModel> send(RequestModel req,
          {Map<String, String>? env,
          CancelToken? cancelToken,
          void Function(String)? onPhase}) =>
      pending.future;
}

class _History extends HistoryNotifier {
  @override
  Future<List<HistoryItem>> build() async => [];
  @override
  Future<void> addToHistory(HistoryItem item) async {}
}

void main() {
  test(
      'late responses follow the sending tab, preserving edited drafts and saved originals',
      () async {
    final service = _Service();
    final scope = ProviderContainer(overrides: [
      apiServiceProvider.overrideWithValue(service),
      historyNotifierProvider.overrideWith(_History.new)
    ]);
    addTearDown(scope.dispose);
    scope.listen(responseNotifierProvider, (_, __) {}, fireImmediately: true);
    final editor = scope.read(requestNotifierProvider.notifier);
    final first = scope.read(requestNotifierProvider);
    expect(sendIssue(first), isNotNull);
    editor.updateUrl('https://example.org/one');
    final pending = scope.read(responseNotifierProvider.notifier).sendRequest();
    editor.updateUrl('https://example.org/edited');
    editor.resetForNewRequest();
    expect(scope.read(responseNotifierProvider).isLoading, isFalse);
    service.pending.complete(const ResponseModel(
        statusCode: 200,
        statusMessage: 'OK',
        headers: {},
        body: 'ok',
        durationMs: 2,
        sizeBytes: 2));
    await pending;
    expect(scope.read(responseNotifierProvider).valueOrNull, isNull);
    editor.open(first);
    final draft = scope.read(requestNotifierProvider);
    expect(draft.url, endsWith('/edited'));
    expect(scope.read(lastExecutedRequestProvider)?.url, endsWith('/one'));
    expect(scope.read(responseNotifierProvider).valueOrNull?.statusCode, 200);
    editor.saved(draft, draft.copyWith(id: 'copy'));
    expect(editor.dirty(draft), isTrue);
    expect(editor.dirty(scope.read(requestNotifierProvider)), isFalse);
    expect(scope.read(responseNotifierProvider).valueOrNull, isNull);
    editor.close('copy');
    expect(editor.tabs, hasLength(2));
  });
  test(
      'HTTP workflow resolves a fresh nested scalar on each run and stops on a missing field',
      () async {
    final editor = WorkflowEditorController();
    addTearDown(editor.dispose);
    final first = editor.appendRequest(
        const RequestModel(id: 'a', url: '{{env.api}}/login'),
        extracts: {'token': r'$.users[0].token'});
    editor.appendRequest(
        RequestModel(
            id: 'b',
            method: 'POST',
            url: '{{api}}/users',
            params: const [
              KeyValueItem(id: 'q', key: 'id', value: '{{vars.token}}'),
              KeyValueItem(
                  id: 'q2', key: 'skip', value: 'bad', isEnabled: false)
            ],
            bodyType: RequestBodyType.json,
            body:
                '{"value":"{{node.${first.id}.response.body.users[0].token}}"}'),
        bearer: '{{vars.token}}');
    final graph = editor.snapshot;
    expect(graph.edges, hasLength(2));
    final dio = Dio();
    addTearDown(dio.close);
    final calls = <RequestOptions>[];
    var counter = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      calls.add(request);
      if (request.uri.path == '/login') counter++;
      handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: counter == 3 ? '{}' : '{"users":[{"token":"mock-$counter"}]}'));
    }));
    final engine = ExecutionEngine(dio: dio);
    for (var i = 1; i <= 3; i++) {
      await engine.runWorkflow(graph.nodes, graph.edges,
          environment: {'api': 'https://example.org'}).drain<void>();
      if (i == 3) break;
      expect(calls, hasLength(i * 2));
      expect(calls.last.method, 'POST');
      expect(calls.last.uri.toString(), 'https://example.org/users?id=mock-$i');
      expect(calls.last.headers['Authorization'], 'Bearer mock-$i');
      expect(calls.last.data, '{"value":"mock-$i"}');
    }
    expect(calls, hasLength(5));
  });
}
