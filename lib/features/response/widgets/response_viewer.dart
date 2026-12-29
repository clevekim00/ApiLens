import '../../workflow_editor/application/request_bridge.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/models/response_model.dart';
import '../../../core/ui/tokens/app_tokens.dart';
import '../../response/providers/response_provider.dart';
import 'response_compare_dialog.dart';

final bodySearchProvider = StateProvider.autoDispose<bool>((ref) => false);

class ResponseViewer extends ConsumerWidget {
  final ResponseModel? response;

  const ResponseViewer({super.key, this.response});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responseState = response != null
        ? AsyncValue.data(response)
        : ref.watch(responseNotifierProvider);

    return responseState.when(
      data: (response) {
        if (response == null) {
          return const _EmptyResponseState();
        }
        return _ResponseContent(response: response);
      },
      loading: () => const _ResponseLoadingState(),
      error: (err, stack) => _ResponseErrorState(error: err),
    );
  }
}

class _ResponseContent extends StatelessWidget {
  final ResponseModel response;

  const _ResponseContent({required this.response});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResponseSummaryBar(response: response),
        if (response.error != null ||
            response.decodeError != null ||
            response.warnings.isNotEmpty)
          Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                  [
                    if (response.error != null) response.error!,
                    if (response.decodeError != null) response.decodeError!,
                    if (response.warnings.isNotEmpty)
                      'JSON에 표시되지 않는 필드가 있습니다. Raw에서 확인하세요.',
                  ].join('\n'),
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error))),
        if (response.messageType != null)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                  '${response.messageType} · ${response.decodeError == null ? "디코딩 완료" : "디코딩 실패"}')),
        Expanded(
          child: DefaultTabController(
            length: response.rawBodyBytes != null ? 3 : 2,
            initialIndex:
                response.decodeError != null && response.rawBodyBytes != null
                    ? 1
                    : 0,
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      theme.colorScheme.primary.withValues(alpha: 0.025),
                      theme.colorScheme.surface,
                    ),
                    border: Border(
                      bottom: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(
                          text:
                              response.protobufResponse ? 'JSON / 결과' : 'Body'),
                      if (response.rawBodyBytes != null) const Tab(text: 'Raw'),
                      Tab(text: 'Headers (${response.headers.length})'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _ResponseBodyTab(response: response),
                      if (response.rawBodyBytes != null)
                        _RawBytesTab(
                            bytes: response.rawBodyBytes!,
                            truncated: response.truncated),
                      _ResponseHeadersTab(response: response),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResponseSummaryBar extends StatelessWidget {
  final ResponseModel response;

  const _ResponseSummaryBar({required this.response});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor(response);

    return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        color: statusColor.withValues(alpha: .06),
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              Text('${response.statusCode} ${response.statusMessage}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: theme.brightness == Brightness.dark
                          ? statusColor
                          : response.isSuccess
                              ? const Color(0xff166534)
                              : const Color(0xff9a3412))),
              const SizedBox(width: 10),
              _ResponseMetricChip(
                  icon: Icons.timer_outlined,
                  label: '${response.durationMs} ms'),
              _ResponseMetricChip(
                  icon: Icons.data_object_outlined,
                  label: _formatSize(response.sizeBytes)),
              if (response.jsonBody != null)
                IconButton(
                    tooltip: 'Compare',
                    icon: const Icon(Icons.difference_outlined, size: 18),
                    onPressed: () => showDialog(
                        context: context,
                        builder: (_) => ResponseCompareDialog(
                            currentJson: response.jsonBody)))
            ])));
  }

  static Color _statusColor(ResponseModel response) {
    if (response.isSuccess) return Colors.green;
    if (response.statusCode >= 300 && response.statusCode < 400) {
      return Colors.orange;
    }
    return Colors.redAccent;
  }

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class _ResponseMetricChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ResponseMetricChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s2),
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
          const SizedBox(width: AppTokens.s1),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponseBodyTab extends ConsumerStatefulWidget {
  final ResponseModel response;

  const _ResponseBodyTab({required this.response});

  @override
  ConsumerState<_ResponseBodyTab> createState() => _ResponseBodyTabState();
}

class _ResponseBodyTabState extends ConsumerState<_ResponseBodyTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bodyText = _bodyAsText(widget.response);
    final matchCount = _countMatches(bodyText, _query);

    if (bodyText.isEmpty) {
      return const _EmptyInlineState(
        icon: Icons.short_text_outlined,
        title: 'Empty body',
        message: 'The response completed without a response payload.',
      );
    }

    return Column(
      children: [
        SizedBox(
            height: 42,
            child: Row(children: [
              if (ref.watch(bodySearchProvider)) ...[
                Expanded(
                    child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        decoration: const InputDecoration(
                            hintText: 'Search body',
                            isDense: true,
                            contentPadding: EdgeInsets.all(8)),
                        onChanged: (v) => setState(() => _query = v))),
                if (_query.trim().isNotEmpty) Text('$matchCount matches'),
                IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                      ref.read(bodySearchProvider.notifier).state = false;
                    })
              ] else ...[
                const Spacer(),
                IconButton(
                    tooltip: 'Search body',
                    onPressed: () =>
                        ref.read(bodySearchProvider.notifier).state = true,
                    icon: const Icon(Icons.search, size: 18)),
              ],
              IconButton(
                  tooltip: 'Copy body',
                  onPressed: () =>
                      _copyToClipboard(context, bodyText, 'Response body'),
                  icon: const Icon(Icons.copy, size: 17))
            ])),
        Expanded(
          child: _query.trim().isNotEmpty
              ? _SearchableBodyView(body: bodyText, query: _query)
              : widget.response.jsonBody != null
                  ? _JsonBodyView(jsonBody: widget.response.jsonBody)
                  : _SearchableBodyView(body: bodyText, query: _query),
        ),
      ],
    );
  }

  String _bodyAsText(ResponseModel response) {
    if (response.jsonBody == null) return response.body;

    try {
      return const JsonEncoder.withIndent('  ').convert(response.jsonBody);
    } catch (_) {
      return response.body;
    }
  }
}

class _JsonBodyView extends StatefulWidget {
  final dynamic jsonBody;

  const _JsonBodyView({required this.jsonBody});

  @override
  State<_JsonBodyView> createState() => _JsonBodyViewState();
}

class _JsonBodyViewState extends State<_JsonBodyView> {
  final Set<String> _collapsedPaths = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <_JsonTreeRowData>[];
    _buildRows(
      rows: rows,
      value: widget.jsonBody,
      path: r'$',
      label: r'$',
      depth: 0,
    );

    return ColoredBox(
      color: _codeBackground(context),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.s3,
              vertical: 0,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.72),
              border: Border(bottom: BorderSide(color: theme.dividerColor)),
            ),
            child: Row(
              children: [
                _TinyMetric(
                  icon: Icons.account_tree_outlined,
                  label: '${rows.length} nodes',
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => setState(_collapsedPaths.clear),
                  icon: const Icon(Icons.unfold_more, size: 16),
                  tooltip: 'Expand all',
                ),
                const SizedBox(width: AppTokens.s1),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _collapsedPaths
                        ..clear()
                        ..addAll(
                          _collectExpandablePaths(widget.jsonBody)
                              .where((path) => path != r'$'),
                        );
                    });
                  },
                  icon: const Icon(Icons.unfold_less, size: 16),
                  tooltip: 'Collapse all',
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppTokens.s3),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                return _JsonTreeRow(
                  row: rows[index],
                  onToggle: rows[index].isExpandable
                      ? () => _toggleCollapsed(rows[index].path)
                      : null,
                  onCopyPath: () => _copyToClipboard(
                    context,
                    rows[index].path,
                    'JSON path',
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _toggleCollapsed(String path) {
    setState(() {
      if (_collapsedPaths.contains(path)) {
        _collapsedPaths.remove(path);
      } else {
        _collapsedPaths.add(path);
      }
    });
  }

  void _buildRows({
    required List<_JsonTreeRowData> rows,
    required dynamic value,
    required String path,
    required String label,
    required int depth,
  }) {
    final expandable = _isExpandable(value);
    final collapsed = _collapsedPaths.contains(path);

    rows.add(
      _JsonTreeRowData(
        path: path,
        label: label,
        value: value,
        depth: depth,
        isExpandable: expandable,
        isCollapsed: collapsed,
      ),
    );

    if (!expandable || collapsed) return;

    if (value is Map) {
      final entries = value.entries.toList()
        ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
      for (final entry in entries) {
        final key = entry.key.toString();
        _buildRows(
          rows: rows,
          value: entry.value,
          path: _objectPath(path, key),
          label: key,
          depth: depth + 1,
        );
      }
      return;
    }

    if (value is List) {
      for (var index = 0; index < value.length; index++) {
        _buildRows(
          rows: rows,
          value: value[index],
          path: '$path[$index]',
          label: '[$index]',
          depth: depth + 1,
        );
      }
    }
  }

  Set<String> _collectExpandablePaths(dynamic value, [String path = r'$']) {
    final paths = <String>{};
    if (!_isExpandable(value)) return paths;

    paths.add(path);
    if (value is Map) {
      for (final entry in value.entries) {
        paths.addAll(
          _collectExpandablePaths(
              entry.value, _objectPath(path, entry.key.toString())),
        );
      }
    } else if (value is List) {
      for (var index = 0; index < value.length; index++) {
        paths.addAll(_collectExpandablePaths(value[index], '$path[$index]'));
      }
    }
    return paths;
  }
}

class _JsonTreeRowData {
  final String path;
  final String label;
  final dynamic value;
  final int depth;
  final bool isExpandable;
  final bool isCollapsed;

  const _JsonTreeRowData({
    required this.path,
    required this.label,
    required this.value,
    required this.depth,
    required this.isExpandable,
    required this.isCollapsed,
  });
}

class _JsonTreeRow extends ConsumerWidget {
  final _JsonTreeRowData row;
  final VoidCallback? onToggle;
  final VoidCallback onCopyPath;

  const _JsonTreeRow({
    required this.row,
    required this.onToggle,
    required this.onCopyPath,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(currentRunProvider);
    final theme = Theme.of(context);
    final valueKind = _jsonKind(row.value);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        child: Padding(
          padding: EdgeInsets.only(left: row.depth.clamp(0, 4) * 12.0),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.s1),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 26,
                  child: row.isExpandable
                      ? IconButton(
                          tooltip:
                              row.isCollapsed ? 'Expand node' : 'Collapse node',
                          onPressed: onToggle,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            row.isCollapsed
                                ? Icons.chevron_right
                                : Icons.expand_more,
                            size: 18,
                          ),
                        )
                      : Icon(
                          Icons.circle,
                          size: 5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.24),
                        ),
                ),
                const SizedBox(width: AppTokens.s1),
                Flexible(
                  flex: 2,
                  child: SelectableText(
                    row.label,
                    maxLines: 1,
                    style: AppTokens.monoStyle.copyWith(
                      color: row.depth == 0
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.s2),
                _JsonKindBadge(kind: valueKind),
                const SizedBox(width: AppTokens.s2),
                Expanded(
                  child: SelectableText(
                    _jsonPreview(row.value),
                    maxLines: 1,
                    style: AppTokens.monoStyle.copyWith(
                      color: _valueColor(context, row.value),
                      fontSize: 12,
                    ),
                  ),
                ),
                if (!row.isExpandable &&
                    row.value != null &&
                    run != null &&
                    identical(
                        run.result.valueOrNull,
                        context
                            .findAncestorWidgetOfExactType<_ResponseContent>()
                            ?.response) &&
                    canCopy(run.request) &&
                    RegExp(r'^\$(?:\.[\w-]+|\[\d+\])+$').hasMatch(row.path))
                  IconButton(
                      tooltip: 'Extract ${row.path}',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.account_tree_outlined, size: 16),
                      onPressed: () =>
                          extractField(context, ref, row.path, row.label)),
                IconButton(
                  onPressed: onCopyPath,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Copy path ${row.path}',
                  icon: const Icon(Icons.copy_all_outlined, size: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JsonKindBadge extends StatelessWidget {
  final String kind;

  const _JsonKindBadge({required this.kind});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s1),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: Alignment.center,
      child: Text(
        kind,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SearchableBodyView extends StatelessWidget {
  final String body;
  final String query;

  const _SearchableBodyView({
    required this.body,
    required this.query,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      color: _codeBackground(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.s4),
        child: SelectableText.rich(
          TextSpan(
            children: _highlightMatches(
              body,
              query,
              AppTokens.monoStyle.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ResponseHeadersTab extends StatefulWidget {
  final ResponseModel response;

  const _ResponseHeadersTab({required this.response});

  @override
  State<_ResponseHeadersTab> createState() => _ResponseHeadersTabState();
}

class _ResponseHeadersTabState extends State<_ResponseHeadersTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.response.headers.isEmpty) {
      return const _EmptyInlineState(
        icon: Icons.notes_outlined,
        title: 'No headers',
        message: 'This response did not include headers.',
      );
    }

    final entries = widget.response.headers.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    final filteredEntries = _filterHeaders(entries, _query);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useStackedRows = constraints.maxWidth < 560;

        return Column(
          children: [
            _HeadersToolBar(
              controller: _searchController,
              visibleCount: filteredEntries.length,
              totalCount: entries.length,
              onChanged: (value) => setState(() => _query = value),
              onClear: () {
                _searchController.clear();
                setState(() => _query = '');
              },
              onCopyAll: () => _copyToClipboard(
                context,
                _headersAsText(entries),
                'Response headers',
              ),
            ),
            Expanded(
              child: filteredEntries.isEmpty
                  ? const _EmptyInlineState(
                      icon: Icons.filter_alt_off_outlined,
                      title: 'No matching headers',
                      message: 'Try a different header name or value.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppTokens.s3),
                      itemCount: filteredEntries.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppTokens.s2),
                      itemBuilder: (context, index) {
                        final entry = filteredEntries[index];
                        final value = entry.value.join(', ');

                        return _HeaderRow(
                          name: entry.key,
                          value: value,
                          stacked: useStackedRows,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  List<MapEntry<String, List<String>>> _filterHeaders(
    List<MapEntry<String, List<String>>> entries,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return entries;

    return entries.where((entry) {
      final value = entry.value.join(', ');
      return entry.key.toLowerCase().contains(normalized) ||
          value.toLowerCase().contains(normalized);
    }).toList();
  }

  String _headersAsText(List<MapEntry<String, List<String>>> entries) {
    return entries
        .map((entry) => '${entry.key}: ${entry.value.join(', ')}')
        .join('\n');
  }
}

class _HeadersToolBar extends StatelessWidget {
  final TextEditingController controller;
  final int visibleCount;
  final int totalCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onCopyAll;

  const _HeadersToolBar({
    required this.controller,
    required this.visibleCount,
    required this.totalCount,
    required this.onChanged,
    required this.onClear,
    required this.onCopyAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasQuery = controller.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppTokens.s2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;
          final searchField = TextField(
            controller: controller,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: 'Filter headers',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: hasQuery
                  ? IconButton(
                      tooltip: 'Clear filter',
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: onClear,
                    )
                  : null,
              isDense: true,
            ),
          );
          final metric = _TinyMetric(
            icon: Icons.notes_outlined,
            label:
                hasQuery ? '$visibleCount of $totalCount' : '$totalCount total',
          );
          final copyButton = TextButton.icon(
            onPressed: onCopyAll,
            icon: const Icon(Icons.copy_all_outlined, size: 16),
            label: const Text('Copy all'),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: AppTokens.s2),
                Row(
                  children: [
                    metric,
                    const Spacer(),
                    copyButton,
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              SizedBox(width: 260, child: searchField),
              const SizedBox(width: AppTokens.s2),
              metric,
              const Spacer(),
              copyButton,
            ],
          );
        },
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  final String name;
  final String value;
  final bool stacked;

  const _HeaderRow({
    required this.name,
    required this.value,
    required this.stacked,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final nameWidget = SelectableText(
      name,
      style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    final valueWidget = SelectableText(
      value,
      style: AppTokens.monoStyle.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
        fontSize: 12,
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppTokens.s3),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          theme.colorScheme.primary.withValues(alpha: 0.025),
          theme.colorScheme.surface,
        ),
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: nameWidget),
                    IconButton(
                      tooltip: 'Copy header',
                      icon: const Icon(Icons.copy_outlined, size: 16),
                      onPressed: () => _copyToClipboard(
                        context,
                        '$name: $value',
                        'Header',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.s1),
                valueWidget,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 180, child: nameWidget),
                const SizedBox(width: AppTokens.s3),
                Expanded(child: valueWidget),
                IconButton(
                  tooltip: 'Copy header',
                  icon: const Icon(Icons.copy_outlined, size: 16),
                  onPressed: () => _copyToClipboard(
                    context,
                    '$name: $value',
                    'Header',
                  ),
                ),
              ],
            ),
    );
  }
}

class _TinyMetric extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TinyMetric({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s2),
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
          ),
          const SizedBox(width: AppTokens.s1),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.70),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyResponseState extends StatelessWidget {
  const _EmptyResponseState();

  @override
  Widget build(BuildContext context) {
    return const _EmptyInlineState(
      icon: Icons.bolt_outlined,
      title: 'No response yet',
      message: 'Send a request to inspect status, headers, and body here.',
    );
  }
}

class _ResponseLoadingState extends StatelessWidget {
  const _ResponseLoadingState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: AppTokens.s3),
          Text(
            'Sending request...',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponseErrorState extends StatelessWidget {
  final Object error;

  const _ResponseErrorState({required this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Container(
        margin: const EdgeInsets.all(AppTokens.s4),
        padding: const EdgeInsets.all(AppTokens.s4),
        decoration: BoxDecoration(
          color: theme.colorScheme.error.withValues(alpha: 0.10),
          border: Border.all(
              color: theme.colorScheme.error.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error),
            const SizedBox(width: AppTokens.s2),
            Flexible(
              child: Text(
                'Error: $error',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyInlineState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyInlineState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 34,
              color: theme.colorScheme.primary.withValues(alpha: 0.65),
            ),
            const SizedBox(height: AppTokens.s3),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTokens.s1),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _codeBackground(BuildContext context) {
  final theme = Theme.of(context);
  final tint = theme.brightness == Brightness.dark
      ? Colors.black.withValues(alpha: 0.16)
      : Colors.white.withValues(alpha: 0.55);

  return Color.alphaBlend(tint, theme.scaffoldBackgroundColor);
}

bool _isExpandable(dynamic value) {
  return (value is Map && value.isNotEmpty) ||
      (value is List && value.isNotEmpty);
}

String _objectPath(String parent, String key) {
  final safeIdentifier = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$');
  if (safeIdentifier.hasMatch(key)) return '$parent.$key';

  final escapedKey = key.replaceAll('\\', r'\\').replaceAll("'", r"\'");
  return "$parent['$escapedKey']";
}

String _jsonKind(dynamic value) {
  if (value is Map) return 'object';
  if (value is List) return 'array';
  if (value is String) return 'string';
  if (value is num) return 'number';
  if (value is bool) return 'bool';
  if (value == null) return 'null';
  return 'value';
}

String _jsonPreview(dynamic value) {
  if (value is Map) {
    if (value.isEmpty) return '{}';
    return '{${value.length} keys}';
  }
  if (value is List) {
    if (value.isEmpty) return '[]';
    return '[${value.length} items]';
  }
  if (value is String) return jsonEncode(value);
  if (value == null) return 'null';
  return value.toString();
}

Color _valueColor(BuildContext context, dynamic value) {
  final theme = Theme.of(context);
  if (value is String) {
    return theme.brightness == Brightness.dark
        ? Colors.greenAccent
        : const Color(0xff166534);
  }
  if (value is num) {
    return theme.brightness == Brightness.dark
        ? Colors.orangeAccent
        : const Color(0xff92400e);
  }
  if (value is bool) return Colors.purpleAccent;
  if (value == null) return theme.colorScheme.onSurface.withValues(alpha: 0.48);
  return theme.colorScheme.onSurface.withValues(alpha: 0.78);
}

int _countMatches(String source, String query) {
  final normalizedQuery = query.trim().toLowerCase();
  if (source.isEmpty || normalizedQuery.isEmpty) return 0;

  var count = 0;
  var start = 0;
  final normalizedSource = source.toLowerCase();
  while (true) {
    final index = normalizedSource.indexOf(normalizedQuery, start);
    if (index == -1) break;
    count++;
    start = index + normalizedQuery.length;
  }
  return count;
}

List<TextSpan> _highlightMatches(
  String source,
  String query,
  TextStyle baseStyle,
  Color highlightColor,
) {
  final normalizedQuery = query.trim().toLowerCase();
  if (source.isEmpty || normalizedQuery.isEmpty) {
    return [TextSpan(text: source, style: baseStyle)];
  }

  final spans = <TextSpan>[];
  final normalizedSource = source.toLowerCase();
  var start = 0;

  while (true) {
    final index = normalizedSource.indexOf(normalizedQuery, start);
    if (index == -1) {
      spans.add(TextSpan(text: source.substring(start), style: baseStyle));
      break;
    }

    if (index > start) {
      spans.add(
          TextSpan(text: source.substring(start, index), style: baseStyle));
    }

    final end = index + normalizedQuery.length;
    spans.add(
      TextSpan(
        text: source.substring(index, end),
        style: baseStyle.copyWith(
          color: highlightColor,
          backgroundColor: highlightColor.withValues(alpha: 0.18),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    start = end;
  }

  return spans;
}

Future<void> _copyToClipboard(
  BuildContext context,
  String value,
  String label,
) async {
  await Clipboard.setData(ClipboardData(text: value));
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$label copied to clipboard')),
  );
}

class _RawBytesTab extends StatefulWidget {
  final Uint8List bytes;
  final bool truncated;
  const _RawBytesTab({required this.bytes, required this.truncated});
  @override
  State<_RawBytesTab> createState() => _RawBytesTabState();
}

class _RawBytesTabState extends State<_RawBytesTab> {
  bool hex = false;
  @override
  Widget build(BuildContext context) {
    // Limit presentation work; copy/save still uses all received bytes.
    final preview = widget.bytes.take(32768).toList();
    String format(List<int> bytes) => hex
        ? bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')
        : base64Encode(bytes);
    return Column(children: [
      Wrap(spacing: 8, children: [
        ChoiceChip(
            label: const Text('Base64'),
            selected: !hex,
            onSelected: (_) => setState(() => hex = false)),
        ChoiceChip(
            label: const Text('Hex'),
            selected: hex,
            onSelected: (_) => setState(() => hex = true)),
        TextButton(
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: format(widget.bytes))),
            child: const Text('원본 복사')),
        TextButton(
            onPressed: widget.truncated
                ? null
                : () async {
                    await FilePicker.platform.saveFile(
                        dialogTitle: '원본 바이너리 저장',
                        fileName: 'response.bin',
                        bytes: widget.bytes);
                  },
            child: const Text('원본 바이너리 저장')),
      ]),
      if (widget.truncated) const Text('부분 수신된 응답입니다.'),
      if (widget.bytes.length > 32768)
        const Text('미리보기는 처음 32KiB만 표시합니다. 복사·저장은 전체 수신값을 사용합니다.'),
      Expanded(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SelectableText(format(preview),
                  style: const TextStyle(fontFamily: 'monospace')))),
    ]);
  }
}
