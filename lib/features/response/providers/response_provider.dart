import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/network/api_service.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/models/response_model.dart';
import '../../request/providers/request_provider.dart';
import '../../request/models/request_model.dart';
import '../../history/providers/history_provider.dart';
import '../../history/models/history_item.dart';
import '../../environments/providers/environment_provider.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../protobuf/application/proto_runtime.dart';

part 'response_provider.g.dart';

// A completion always writes to its original tab, never the visible tab.
class RequestRun {
  final RequestModel request;
  final int? environment;
  final DateTime started = DateTime.now();
  final CancelToken token = CancelToken();
  String phase = '처리 중';
  String environmentName = '';
  AsyncValue<ResponseModel?> result = const AsyncLoading();
  RequestRun(this.request, this.environment);
}

final requestRunsProvider = StateProvider<Map<String, RequestRun>>((ref) => {});
final currentRunProvider = Provider((ref) {
  final id = ref.watch(requestNotifierProvider.select((r) => r.id));
  // Watch the collection so progress updates on the same run also rebuild.
  return ref.watch(requestRunsProvider)[id];
});
final lastExecutedRequestProvider = Provider((ref) => ref
    .watch(requestRunsProvider)[
        ref.watch(requestNotifierProvider.select((r) => r.id))]
    ?.request);
final protobufExecutionPhaseProvider = Provider((ref) =>
    ref
        .watch(requestRunsProvider)[
            ref.watch(requestNotifierProvider.select((r) => r.id))]
        ?.phase ??
    '처리 중');

String? sendIssue(RequestModel request) {
  if (request.url.trim().isEmpty) return 'URL을 입력하세요.';
  final c = request.protobuf;
  if (request.bodyType == RequestBodyType.protobuf) {
    if (['GET', 'HEAD'].contains(request.method)) {
      return 'GET/HEAD에서는 Protobuf 본문을 사용할 수 없습니다.';
    }
    if (c?.schemaHash == null || c?.requestType == null) {
      return 'Protobuf 스키마와 요청 타입을 선택하세요.';
    }
  }
  if (c != null &&
      c.decodeResponse &&
      ((c.responseSchemaHash ?? c.schemaHash) == null ||
          c.successType == null)) {
    return 'Protobuf 응답 스키마와 성공 타입을 선택하거나 응답 해석을 끄세요.';
  }
  return null;
}

// Standalone ApiService Provider
@riverpod
ApiService apiService(ApiServiceRef ref) {
  return ApiService(DioClient(), protoRuntime: ref.read(protoRuntimeProvider));
}

@riverpod
class ResponseNotifier extends _$ResponseNotifier {
  @override
  AsyncValue<ResponseModel?> build() {
    AsyncValue<ResponseModel?> current() =>
        ref
            .read(requestRunsProvider)[ref.read(requestNotifierProvider).id]
            ?.result ??
        const AsyncData(null);
    ref.listen(requestRunsProvider, (_, __) => state = current());
    ref.listen(requestNotifierProvider.select((r) => r.id),
        (_, __) => state = current());
    return current();
  }

  void cancel() => ref.read(currentRunProvider)?.token.cancel();
  void forget(String id) {
    final runs = ref.read(requestRunsProvider.notifier);
    runs.state[id]?.token.cancel();
    runs.state = {...runs.state}..remove(id);
  }

  Future<void> sendRequest() async {
    final request = ref.read(requestNotifierProvider);
    final runs = ref.read(requestRunsProvider.notifier);
    if (runs.state[request.id]?.result.isLoading == true) return;
    final run = RequestRun(request, ref.read(activeEnvironmentIdProvider));
    runs.state = {...runs.state, request.id: run};
    void publish(AsyncValue<ResponseModel?> value) {
      if (!runs.mounted || !identical(runs.state[request.id], run)) return;
      run.result = value;
      runs.state = {...runs.state};
    }

    final service = ref.read(apiServiceProvider);
    final keep = ref.keepAlive();
    try {
      // Fetch Active Environment Variables
      Map<String, String>? envVars;
      final activeId = run.environment;
      if (activeId != null) {
        final list = await ref.read(environmentListProvider.future);
        final item = list.where((e) => e.id == activeId).firstOrNull;
        if (item != null) {
          run.environmentName = item.name;
          try {
            envVars = Map<String, String>.from(jsonDecode(item.variablesJson));
          } catch (_) {}
        }
      }

      final response = await service.send(request,
          env: envVars, cancelToken: run.token, onPhase: (phase) {
        run.phase = phase;
        publish(const AsyncLoading());
      });
      if (!runs.mounted || !identical(runs.state[request.id], run)) return;
      publish(AsyncData(response));

      if (run.token.isCancelled) return;
      // Auto-save to history
      final historyItem = HistoryItem()
        ..createdAt = DateTime.now()
        ..method = request.method
        ..url = request.url
        ..headersJson = jsonEncode(request.headers
            .map((e) =>
                {'key': e.key, 'value': e.value, 'isEnabled': e.isEnabled})
            .toList())
        ..paramsJson = jsonEncode(request.params
            .map((e) =>
                {'key': e.key, 'value': e.value, 'isEnabled': e.isEnabled})
            .toList())
        ..body = request.body
        ..authJson = jsonEncode({
          'type': request.authType.name,
          'data': request.authData ?? {},
          'requestSnapshot': request.toJson(),
        })
        ..statusCode = response.statusCode
        ..durationMs = response.durationMs;

      try {
        await ref
            .read(historyNotifierProvider.notifier)
            .addToHistory(historyItem);
      } catch (_) {
        /* Keep the completed HTTP result if history storage fails. */
      }
    } catch (e, st) {
      publish(AsyncError(e, st));
    } finally {
      keep.close();
    }
  }

  void clearResponse() {
    forget(ref.read(requestNotifierProvider).id);
  }
}
