import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:apilens/core/database/database_provider.dart';
import 'package:apilens/core/network/api_service.dart';
import 'package:apilens/core/network/dio_client.dart';
import 'package:apilens/features/request/providers/request_provider.dart';
import 'package:apilens/features/response/providers/response_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ffi';
import 'dart:io';
import 'package:apilens/features/dashboard/application/dashboard_stats.dart';
import 'package:apilens/features/history/models/history_item.dart';
import 'package:apilens/features/history/repositories/history_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

void main() {
  final binary = Platform.environment['ISAR_LIBRARY'];
  test('real Isar projections, change notifications, range and delete',
      () async {
    await Isar.initializeIsarCore(libraries: {Abi.current(): binary!});
    final dir = await Directory.systemTemp.createTemp('apilens-stats-');
    final db = await Isar.open([HistoryItemSchema],
        name: 'dashqa', directory: dir.path, inspector: false);
    addTearDown(() async {
      await db.close(deleteFromDisk: true);
      await dir.delete(recursive: true);
    });
    final repository = HistoryRepository(db);
    final now = DateTime.now();
    final start = now.subtract(const Duration(hours: 1));
    final changed = repository
        .watchHistory()
        .take(2)
        .toList()
        .timeout(const Duration(seconds: 5));
    for (int i = 0; i < 64; i++) {
      await repository.addHistory(HistoryItem()
        ..createdAt = now.subtract(Duration(minutes: i))
        ..method = 'GET'
        ..url = 'https://example.com/$i?token=hidden'
        ..headersJson = '[]'
        ..paramsJson = '[]'
        ..body = null
        ..authJson = '{}'
        ..statusCode = i % 2 == 0 ? 200 : 500
        ..durationMs = i + 1);
    }
    await changed;
    final window = await repository.readWindow(start, now);
    expect(window.recent, hasLength(10));
    expect(window.recent.first.endpoint, 'https://example.com/0');
    expect(window.recent[1].status, 500);
    expect(window.recent[1].ms, 2);
    expect(window.times, hasLength(61));
    expect((await repository.getHistory(query: 'example')), hasLength(50));
    final stats = DashboardStats.calculate(window, DashboardPeriod.hour, now);
    expect(stats.successes, 31);
    expect(stats.failures, 30);
    expect(stats.p95Ms, 58);
    final latest = window.recent.first.id;
    expect((await repository.byId(latest))!.url, endsWith('token=hidden'));
    await repository.deleteHistory(latest);
    expect((await repository.readWindow(start, now)).times, hasLength(60));
    await repository.clearHistory();
    expect((await repository.readWindow(start, now)).times, isEmpty);
    // Intercept only the transport. Exercise the normal send → Isar → dashboard path.
    final client = DioClient();
    client.dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: Uint8List.fromList(utf8.encode('{"id":1}'))))));
    final container = ProviderContainer(overrides: [
      apiServiceProvider.overrideWithValue(ApiService(client)),
      isarDatabaseProvider.overrideWith((_) async => db),
    ]);
    addTearDown(container.dispose);
    final dashboard = dashboardProvider(DashboardPeriod.day);
    final updated = Completer<DashboardStats>();
    container.listen(dashboard, (_, state) {
      state.whenData((stats) {
        if (stats.total > 0 && !updated.isCompleted) updated.complete(stats);
      });
    });
    expect((await container.read(dashboard.future)).total, 0);
    container.listen(responseNotifierProvider, (_, __) {});
    container
        .read(requestNotifierProvider.notifier)
        .updateUrl('https://example.com/todos/1');
    await container.read(responseNotifierProvider.notifier).sendRequest();
    final live = await updated.future.timeout(const Duration(seconds: 5));
    expect(live.total, 1);
    expect(live.successes, 1);
    expect(live.recent.single.endpoint, 'https://example.com/todos/1');
    expect(live.recent.single.method, 'GET');
  },
      skip: binary == null
          ? 'Set ISAR_LIBRARY to the local Isar native library.'
          : false);
}
