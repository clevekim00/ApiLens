import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../application/dashboard_stats.dart';

class TrafficChart extends StatelessWidget {
  final List<TrafficBin> bins;
  const TrafficChart({super.key, required this.bins});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = AppLocalizations.of(context).translate;
    final weekly = bins.length == 7;
    final short = DateFormat(weekly ? 'MM/dd' : 'HH:mm');
    final full = DateFormat('MM/dd HH:mm');
    final peak = bins.map((b) => b.total).reduce(math.max);
    final top = math.max(1, peak);
    final ink = theme.colorScheme.onSurfaceVariant;
    final label = theme.textTheme.bodySmall?.copyWith(color: ink);
    final color = theme.brightness == Brightness.dark
        ? const Color(0xff80adff)
        : const Color(0xff3468de);
    final error = theme.brightness == Brightness.dark
        ? const Color(0xffff9984)
        : const Color(0xffc44235);
    Widget legend(Color c, String title) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 10, color: c),
          const SizedBox(width: 6),
          Text(title, style: label)
        ]);
    Widget bar(TrafficBin bin, double width) {
      final message =
          "${full.format(bin.start)} – ${full.format(bin.end)}\n${tr('requests_total')}  ${bin.total}   ·   ${tr('dash_errors')}  ${bin.errors}";
      return Expanded(
          child: Tooltip(
              message: message,
              waitDuration: Duration.zero,
              child: Semantics(
                  label: message,
                  child: Container(
                      color: Colors.transparent,
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                          width: width,
                          height: bin.total == 0
                              ? 0
                              : math.max(3, 100 * bin.total / top),
                          child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4)),
                              child: Column(children: [
                                if (bin.errors > 0)
                                  Expanded(
                                      flex: bin.errors,
                                      child: ColoredBox(
                                          color: error,
                                          child: const SizedBox.expand())),
                                if (bin.total > bin.errors)
                                  Expanded(
                                      flex: bin.total - bin.errors,
                                      child: ColoredBox(
                                          color: color,
                                          child: const SizedBox.expand()))
                              ])))))));
    }

    return DecoratedBox(
        decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(14)),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(tr('dash_traffic'),
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        Wrap(spacing: 15, children: [
                          legend(color, tr('dash_responses')),
                          legend(error, tr('dash_errors'))
                        ])
                      ]),
                  const SizedBox(height: 16),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                        height: 110,
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('$top', style: label),
                              if (top > 1 && top.isEven)
                                Text('${top ~/ 2}', style: label),
                              Text('0', style: label)
                            ])),
                    const SizedBox(width: 10),
                    Expanded(child: LayoutBuilder(builder: (context, c) {
                      final width =
                          (c.maxWidth / bins.length * .64).clamp(4.0, 42.0);
                      return Column(children: [
                        const SizedBox(height: 5),
                        SizedBox(
                            height: 100,
                            child: Stack(children: [
                              Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    for (int i = 0; i <= 4; i++)
                                      Divider(
                                          height: 1, color: theme.dividerColor)
                                  ]),
                              Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final bin in bins) bar(bin, width)
                                  ])
                            ])),
                        const SizedBox(height: 8),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final i in (c.maxWidth < 400
                                  ? [0, 2, 4]
                                  : [0, 1, 2, 3, 4]))
                                Text(
                                    short.format(bins.first.start.add(Duration(
                                        microseconds: bins.last.end
                                                .difference(bins.first.start)
                                                .inMicroseconds *
                                            i ~/
                                            4))),
                                    style: label),
                            ])
                      ]);
                    }))
                  ]),
                ])));
  }
}
