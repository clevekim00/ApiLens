import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apilens/core/l10n/app_localizations.dart';
import 'package:apilens/core/services/navigation_provider.dart';
import 'package:apilens/features/dashboard/application/dashboard_stats.dart';
import 'package:apilens/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:apilens/features/dashboard/presentation/widgets/stat_card.dart';
import 'package:apilens/features/dashboard/presentation/widgets/traffic_chart.dart';
import 'package:apilens/features/history/models/history_item.dart';
import 'package:apilens/features/history/models/history_window.dart';
import 'package:apilens/features/history/providers/history_provider.dart';
import 'package:apilens/features/history/repositories/history_repository.dart';
import 'package:apilens/features/request/providers/request_provider.dart';

class _Repo extends Fake implements HistoryRepository {
  final changes = StreamController<void>.broadcast();
  bool empty = true;
  bool fail = false;
  @override
  Stream<void> watchHistory() async* {
    yield null;
    yield* changes.stream;
  }

  @override
  Future<HistoryItem?> byId(int id) async => HistoryItem()
    ..id = id
    ..method = 'GET'
    ..url = 'https://example.com/one?test=1'
    ..authJson = '{}'
    ..headersJson = '[]'
    ..paramsJson = '[]'
    ..body = null;
  @override
  Future<HistoryWindow> readWindow(DateTime start, DateTime end) async {
    if (fail) throw StateError('Unavailable');
    if (empty) return const HistoryWindow([], [], [], []);
    return HistoryWindow([
      end,
      start
    ], [
      200,
      500
    ], [
      20,
      40
    ], [
      (
        id: 1,
        method: 'GET',
        endpoint: 'example.com/one',
        time: end,
        status: 200,
        ms: 20
      )
    ]);
  }
}

void main() {
  test(
      'rolling window includes boundaries, separates redirects, excludes missing latency',
      () {
    final now = DateTime.utc(2026, 12, 29);
    final input = HistoryWindow([
      for (final min in [0, 1, 2, 5, 60, 61, -1])
        now.subtract(Duration(minutes: min))
    ], [
      200,
      302,
      404,
      0,
      204,
      503,
      500
    ], [
      10,
      20,
      30,
      0,
      40,
      80,
      90
    ], []);
    final stats = DashboardStats.calculate(input, DashboardPeriod.hour, now);
    expect(stats.total, 5);
    expect(stats.successes, 2);
    expect(stats.failures, 2);
    expect(stats.averageMs, 25);
    expect(stats.p95Ms, 40);
    expect(stats.traffic.first.total, 1);
    expect(stats.traffic.last.total, 4);
    expect(stats.traffic.last.errors, 2);
    expect(
        HistoryWindow.endpoint(
            'https://name:pass@example.com/users?token=hidden#part'),
        'https://example.com/users');
    expect(
        DashboardStats.calculate(
                HistoryWindow([now], [0], [0], []), DashboardPeriod.day, now)
            .averageMs,
        isNull);
  });

  test('p95 is the nearest rank and samples are not capped at 50', () {
    final now = DateTime.now();
    final stats = DashboardStats.calculate(
        HistoryWindow(List.filled(100, now), List.filled(100, 201),
            List.generate(100, (i) => 100 - i), []),
        DashboardPeriod.week,
        now);
    expect(stats.total, 100);
    expect(stats.p95Ms, 95);
    expect(stats.traffic.last.total, 100);
  });

  testWidgets(
      'updates on insert and deletion, switches period, restores a new tab and retries',
      (t) async {
    final repo = _Repo();
    final container = ProviderContainer(overrides: [
      historyRepositoryProvider.overrideWith((ref) async => repo)
    ]);

    addTearDown(repo.changes.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1200, 840);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            localizationsDelegates: [AppLocalizations.delegate],
            home: Scaffold(body: DashboardScreen()))));
    await t.pumpAndSettle();
    expect(find.text('No HTTP requests in this period.'), findsOneWidget);
    repo.empty = false;
    repo.changes.add(null);
    await t.pumpAndSettle();
    expect(find.byType(StatCard), findsNWidgets(4));
    expect(find.text('50.0%'), findsOneWidget);
    expect(find.text('30 ms'), findsOneWidget);
    expect(
        t.widget<TrafficChart>(find.byType(TrafficChart)).bins, hasLength(24));
    await t.tap(find.byKey(const Key('period_week')));
    await t.pumpAndSettle();
    expect(
        t.widget<TrafficChart>(find.byType(TrafficChart)).bins, hasLength(7));
    for (final width in [800, 660, 390, 320]) {
      t.view.physicalSize = Size(width.toDouble(), 900);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
    container.listen(requestNotifierProvider, (_, __) {});
    container.read(navigationProvider.notifier).setIndex(0);
    final id = container.read(requestNotifierProvider).id;
    await t.ensureVisible(find.byKey(const Key('history_1')));
    await t.tap(find.byKey(const Key('history_1')));
    await t.pumpAndSettle();
    final request = container.read(requestNotifierProvider);
    expect(container.read(navigationProvider), 1);
    expect(request.id, isNot(id));
    expect(request.url, endsWith('one?test=1'));
    repo.empty = true;
    repo.changes.add(null);
    await t.pumpAndSettle();
    expect(find.byType(StatCard), findsNothing);
    repo.fail = true;
    repo.changes.add(null);
    await t.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    repo.fail = false;
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('Open requests'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    container.dispose();
  });
}
