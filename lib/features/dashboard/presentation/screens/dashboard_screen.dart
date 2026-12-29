import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/services/navigation_provider.dart';
import '../../../history/application/restore_history.dart';
import '../../../history/models/history_window.dart';
import '../../../history/providers/history_provider.dart';
import '../../application/dashboard_stats.dart';
import '../widgets/stat_card.dart';
import '../widgets/traffic_chart.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final bool active;
  const DashboardScreen({super.key, this.active = true});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DashboardPeriod period = DashboardPeriod.day;
  Future<void> openEntry(HistoryEntry entry) async {
    try {
      final repo = await ref.read(historyRepositoryProvider.future);
      final item = await repo.byId(entry.id);
      if (!mounted || !widget.active) return;
      if (item == null) throw StateError('Removed');
      restoreHistory(ref, item);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              AppLocalizations.of(context).translate('dash_restore_error'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    final tr = AppLocalizations.of(context).translate;
    final theme = Theme.of(context);
    final provider = dashboardProvider(period);
    final result = ref.watch(provider);
    void refresh() => ref.invalidate(historyRepositoryProvider);
    Widget notice(
            IconData icon, String title, String action, VoidCallback onTap) =>
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 58, horizontal: 12),
            child: Center(
                child: Column(children: [
              Icon(icon, size: 34, color: theme.colorScheme.primary),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onTap, child: Text(action))
            ])));
    return LayoutBuilder(builder: (context, c) {
      final inset = c.maxWidth < 650 ? 12.0 : 20.0;
      return ListView(
          key: PageStorageKey('dashboard-$period'),
          padding: EdgeInsets.all(inset),
          children: [
            Wrap(
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('dash_title'),
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                            [
                              tr('dash_source'),
                              if (result.hasValue)
                                DateFormat('HH:mm:ss')
                                    .format(result.requireValue.end)
                            ].join('  ·  '),
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant))
                      ]),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    SegmentedButton<DashboardPeriod>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                            visualDensity: VisualDensity.compact),
                        segments: [
                          for (final p in DashboardPeriod.values)
                            ButtonSegment(
                                value: p,
                                label: Text(tr('dash_${p.label}'),
                                    key: Key('period_${p.label}')))
                        ],
                        selected: {period},
                        onSelectionChanged: (s) =>
                            setState(() => period = s.single)),
                    IconButton(
                        tooltip: tr('dash_refresh'),
                        onPressed: refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 20))
                  ])
                ]),
            const SizedBox(height: 16),
            result.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => notice(Icons.warning_amber_rounded,
                    tr('dash_error'), tr('dash_retry'), refresh),
                data: (stats) {
                  if (stats.total == 0) {
                    return notice(Icons.history_rounded, tr('dash_empty'),
                        tr('dash_open'), () {
                      ref.read(clientProtocolProvider.notifier).state =
                          ClientProtocol.http;
                      ref.read(navigationProvider.notifier).setIndex(1);
                    });
                  }
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _cards(stats),
                        const SizedBox(height: 14),
                        TrafficChart(bins: stats.traffic),
                        const SizedBox(height: 18),
                        Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(tr('dash_recent'),
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                              Text(tr('dash_restore'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant)),
                            ]),
                        const SizedBox(height: 10),
                        Material(
                            color: theme.colorScheme.surface,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: theme.dividerColor)),
                            clipBehavior: Clip.antiAlias,
                            child: Column(children: [
                              for (final e in stats.recent) ...[
                                if (e != stats.recent.first)
                                  const Divider(height: 1),
                                _RecentRow(entry: e, onTap: () => openEntry(e))
                              ]
                            ]))
                      ]);
                })
          ]);
    });
  }

  Widget _cards(DashboardStats stats) {
    final tr = AppLocalizations.of(context).translate;
    final theme = Theme.of(context);
    final count = NumberFormat.decimalPattern(
            Localizations.localeOf(context).languageCode)
        .format;
    String rate(int n) => '${(100 * n / stats.total).toStringAsFixed(1)}%';
    String ms(int? n) => n == null ? '—' : '${count(n)} ms';
    final cards = [
      StatCard(
          title: tr('requests_total'),
          value: count(stats.total),
          detail: tr('dash_${period.label}'),
          icon: Icons.swap_horiz_rounded,
          color: theme.colorScheme.primary),
      StatCard(
          title: tr('dash_success'),
          value: rate(stats.successes),
          detail: '2xx  ·  ${count(stats.successes)}',
          icon: Icons.check_circle_outline,
          color: Colors.teal),
      StatCard(
          title: tr('dash_avg'),
          value: ms(stats.averageMs),
          detail: 'P95  ·  ${ms(stats.p95Ms)}',
          icon: Icons.timer_outlined,
          color: Colors.blue),
      StatCard(
          title: tr('dash_errors'),
          value: count(stats.failures),
          detail: '${tr('dash_error_rate')}  ·  ${rate(stats.failures)}',
          icon: Icons.error_outline,
          color: theme.colorScheme.error)
    ];
    return LayoutBuilder(builder: (context, c) {
      final n = c.maxWidth >= 660 ? 4 : 2;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final card in cards)
          SizedBox(width: (c.maxWidth - 10 * (n - 1)) / n, child: card)
      ]);
    });
  }
}

class _RecentRow extends StatelessWidget {
  final HistoryEntry entry;
  final VoidCallback onTap;
  const _RecentRow({required this.entry, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = entry;
    final dark = theme.brightness == Brightness.dark;
    final statusColor = isFailure(e.status)
        ? theme.colorScheme.error
        : (e.status >= 200 && e.status < 300
            ? (dark ? Colors.tealAccent : Colors.teal.shade800)
            : theme.colorScheme.onSurfaceVariant);
    final path = Text(e.endpoint,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium);
    final time = Text(DateFormat('MM/dd HH:mm:ss').format(e.time.toLocal()),
        style: theme.textTheme.bodySmall);
    return InkWell(
        key: ValueKey('history_${e.id}'),
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: LayoutBuilder(builder: (context, c) {
              final small = c.maxWidth < 570;
              return Row(children: [
                SizedBox(
                    width: 62,
                    child: Text(e.method,
                        style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary))),
                Expanded(
                    child: small
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [path, time])
                        : path),
                if (!small)
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: time),
                DecoratedBox(
                    decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(6)),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        child: Text(e.status == 0 ? 'ERR' : '${e.status}',
                            style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: statusColor)))),
                SizedBox(
                    width: small ? 68 : 92,
                    child: FittedBox(
                        alignment: Alignment.centerRight,
                        fit: BoxFit.scaleDown,
                        child: Text(e.status == 0 ? '—' : '${e.ms} ms',
                            style: theme.textTheme.bodySmall))),
                const SizedBox(width: 8),
                Icon(Icons.open_in_new_rounded,
                    size: 15, color: theme.colorScheme.onSurfaceVariant)
              ]);
            })));
  }
}
