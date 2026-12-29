import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../history/models/history_window.dart';
import '../../history/providers/history_provider.dart';

enum DashboardPeriod {
  hour(Duration(hours: 1), 12, 'hour'),
  day(Duration(hours: 24), 24, 'day'),
  week(Duration(days: 7), 7, 'week');

  const DashboardPeriod(this.duration, this.bins, this.label);
  final Duration duration;
  final int bins;
  final String label;
}

typedef TrafficBin = ({DateTime start, DateTime end, int total, int errors});

bool isFailure(int status) => status == 0 || status >= 400;

class DashboardStats {
  final DateTime end;
  final int total;
  final int successes;
  final int failures;
  final int? averageMs;
  final int? p95Ms;
  final List<TrafficBin> traffic;
  final List<HistoryEntry> recent;
  DashboardStats._(this.end, this.total, this.successes, this.failures,
      this.averageMs, this.p95Ms, this.traffic, this.recent);

  factory DashboardStats.calculate(
      HistoryWindow input, DashboardPeriod period, DateTime end) {
    final start = end.subtract(period.duration);
    final span = period.duration.inMicroseconds ~/ period.bins;
    final totals = List.filled(period.bins, 0);
    final errors = List.filled(period.bins, 0);
    final durations = <int>[];
    int successes = 0, failures = 0, sum = 0, total = 0;
    for (int i = 0; i < input.times.length; i++) {
      final elapsed = input.times[i].difference(start).inMicroseconds;
      if (elapsed < 0 || elapsed > period.duration.inMicroseconds) continue;
      final bucket = (elapsed ~/ span).clamp(0, period.bins - 1);
      totals[bucket]++;
      total++;
      final code = input.statuses[i];
      if (code >= 200 && code < 300) successes++;
      if (isFailure(code)) {
        failures++;
        errors[bucket]++;
      }
      if (code > 0 && input.durations[i] >= 0) {
        durations.add(input.durations[i]);
        sum += input.durations[i];
      }
    }
    durations.sort();
    DateTime edge(int i) => start.add(Duration(microseconds: i * span));
    return DashboardStats._(
        end,
        total,
        successes,
        failures,
        durations.isEmpty ? null : (sum / durations.length).round(),
        durations.isEmpty
            ? null
            : durations[(durations.length * .95).ceil() - 1],
        [
          for (int i = 0; i < period.bins; i++)
            (
              start: edge(i),
              end: edge(i + 1),
              total: totals[i],
              errors: errors[i]
            )
        ],
        input.recent);
  }
}

final dashboardProvider = StreamProvider.autoDispose
    .family<DashboardStats, DashboardPeriod>((ref, period) async* {
  // Subscribe before the first read, including deletes from other views.
  final source = ref.watch(historyRepositoryProvider.future);
  final timer =
      Timer.periodic(const Duration(minutes: 1), (_) => ref.invalidateSelf());
  ref.onDispose(timer.cancel);
  final repository = await source;
  yield* repository.watchHistory().asyncMap((_) async {
    final now = DateTime.now();
    final window =
        await repository.readWindow(now.subtract(period.duration), now);
    return DashboardStats.calculate(window, period, now);
  });
});
