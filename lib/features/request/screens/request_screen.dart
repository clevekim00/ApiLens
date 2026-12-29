import '../../protobuf/presentation/protobuf_workbench.dart';
import '../../workflow_editor/application/request_bridge.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../providers/request_provider.dart';
import '../../response/providers/response_provider.dart';
import '../../response/widgets/response_viewer.dart';
import 'package:apilens/features/request/widgets/url_bar.dart';
import '../../../../core/ui/tokens/app_tokens.dart';
import '../models/request_model.dart';
import '../widgets/key_value_editor.dart';
import '../widgets/body_editor.dart';
import '../widgets/auth_editor.dart';
import '../widgets/auto_header_list.dart';
import '../../../../core/network/request_header_builder.dart';
import '../../history/widgets/history_panel.dart';
import '../../environments/widgets/environment_selector.dart';
import '../../../../core/utils/curl_parser.dart';
import '../../../../core/utils/curl_exporter.dart';
import '../../settings/screens/settings_screen.dart';
import '../widgets/request_tabs.dart';
import '../../../core/services/navigation_provider.dart';
import '../../environments/providers/environment_provider.dart';
import 'dart:convert';
import '../../../../core/widgets/info_button.dart';

import '../../../../features/websocket/presentation/widgets/websocket_client_panel.dart';
import '../../../../features/graphql/presentation/screens/graphql_client_tab.dart';
import '../../workflow_editor/presentation/workflow_editor_screen.dart';
import '../../workgroup/presentation/widgets/workgroup_selector.dart';
import '../../workgroup/presentation/widgets/workgroup_explorer.dart';

class RequestScreen extends ConsumerStatefulWidget {
  final bool isStandalone;

  const RequestScreen({super.key, this.isStandalone = true});

  @override
  ConsumerState<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends ConsumerState<RequestScreen> {
  bool? _showProto;
  static const double _sidebarWidth = 320;
  static const double _persistentSidebarBreakpoint = 900;
  static const double _responseAsideBreakpoint = 940;
  double _across = .54, _down = .49;
  bool _fullResponse = false;
  final _urlFocus = FocusNode();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _urlFocus.context != null &&
          ref.read(requestNotifierProvider).url.isEmpty) {
        _urlFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _urlFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final request = ref.watch(requestNotifierProvider);
    final protocol = ref.watch(clientProtocolProvider);
    final tr = AppLocalizations.of(context).translate;
    ref.listen(requestNotifierProvider.select((r) => r.id), (_, __) {
      setState(() {
        _showProto = null;
        _fullResponse = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _urlFocus.context != null) _urlFocus.requestFocus();
      });
    });
    final responseState = ref.watch(responseNotifierProvider);
    final isLoading = responseState.isLoading;

    void onSend() {
      final issue = sendIssue(ref.read(requestNotifierProvider));
      if (issue != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(issue)));
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      ref.read(responseNotifierProvider.notifier).sendRequest();
    }

    Widget body = CallbackShortcuts(
      bindings: {
        for (final meta in [false, true]) ...{
          SingleActivator(LogicalKeyboardKey.keyS, meta: meta, control: !meta):
              () => saveDraft(context, ref),
          SingleActivator(LogicalKeyboardKey.keyS,
              meta: meta,
              control: !meta,
              shift: true): () => saveDraft(context, ref, asCopy: true),
          SingleActivator(LogicalKeyboardKey.keyL, meta: meta, control: !meta):
              () => _urlFocus.requestFocus(),
          SingleActivator(LogicalKeyboardKey.keyF, meta: meta, control: !meta):
              () => ref.read(bodySearchProvider.notifier).state = true,
          SingleActivator(LogicalKeyboardKey.keyW, meta: meta, control: !meta):
              () => closeDraft(context, ref, request)
        },
        const SingleActivator(LogicalKeyboardKey.enter, control: true): onSend,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): onSend,
      },
      child: Focus(
        autofocus: true,
        child: _buildHttpWorkspace(
          context: context,
          request: request,
          isLoading: isLoading,
          onSend: onSend,
        ),
      ),
    );

    if (!widget.isStandalone) {
      return KeyedSubtree(
        key: const Key('screen_request_builder'),
        child: Column(children: [
          Row(children: [
            PopupMenuButton<ClientProtocol>(
                tooltip: tr('new'),
                onSelected: (v) =>
                    ref.read(clientProtocolProvider.notifier).state = v,
                itemBuilder: (_) => const [
                      PopupMenuItem(
                          value: ClientProtocol.http,
                          child: Text('HTTP / REST')),
                      PopupMenuItem(
                          value: ClientProtocol.webSocket,
                          child: Text('WebSocket')),
                      PopupMenuItem(
                          value: ClientProtocol.graphQL, child: Text('GraphQL'))
                    ],
                child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(children: [
                      Text(['HTTP', 'WebSocket', 'GraphQL'][protocol.index],
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Icon(Icons.expand_more, size: 16)
                    ]))),
            if (protocol == ClientProtocol.http)
              const Expanded(child: RequestTabs()),
          ]),
          const Divider(height: 1),
          Expanded(
              child: switch (protocol) {
            ClientProtocol.http => body,
            ClientProtocol.webSocket => const WebSocketClientPanel(),
            ClientProtocol.graphQL => const GraphQLClientTab(),
          })
        ]),
      );
    }

    return DefaultTabController(
      length: 3, // HTTP, WebSocket, GraphQL
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showPersistentSidebar =
              constraints.maxWidth >= _persistentSidebarBreakpoint;

          return Scaffold(
            key: const Key('screen_request_builder'),
            drawer: showPersistentSidebar
                ? null
                : Drawer(
                    width: _sidebarWidth,
                    child: _RequestSidebarDrawer(
                      onClose: () => Navigator.of(context).pop(),
                    ),
                  ),
            appBar: AppBar(
              leading: showPersistentSidebar
                  ? null
                  : Builder(
                      builder: (context) {
                        return IconButton(
                          key: const Key('btn_open_sidebar'),
                          icon: const Icon(Icons.view_sidebar_outlined),
                          tooltip: 'Open Workspace Sidebar',
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        );
                      },
                    ),
              title: const Text('ApiLens'),
              centerTitle: false,
              elevation: 0,
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'HTTP / REST'),
                  Tab(key: Key('tab_websocket'), text: 'WebSocket'),
                  Tab(text: 'GraphQL'),
                ],
              ),
              actions: [
                IconButton(
                  key: const Key('menu_workflow'),
                  icon: const Icon(Icons.account_tree_outlined),
                  tooltip: 'Workflow Editor',
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const WorkflowEditorScreen()));
                  },
                ),
                PopupMenuButton<String>(
                  key: const Key('btn_more_actions'),
                  onSelected: (val) {
                    if (val == 'workflow') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const WorkflowEditorScreen(),
                        ),
                      );
                    }
                    if (val == 'import') {
                      _showImportDialog(context, ref);
                    }
                    if (val == 'export') {
                      _showExportDialog(context, ref);
                    }
                    if (val == 'settings') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                        value: 'workflow', child: Text('Workflow Editor')),
                    const PopupMenuItem(
                        value: 'import', child: Text('Import cURL')),
                    const PopupMenuItem(
                        value: 'export', child: Text('Copy as cURL')),
                    const PopupMenuItem(
                        value: 'settings',
                        key: Key('menu_settings'),
                        child: Text('Settings')),
                  ],
                ),
                const SizedBox(width: 8),
              ],
            ),
            body: _buildScreenBody(
              context: context,
              request: request,
              isLoading: isLoading,
              onSend: onSend,
              showPersistentSidebar: showPersistentSidebar,
            ),
          );
        },
      ),
    );
  }

  Widget _buildScreenBody({
    required BuildContext context,
    required RequestModel request,
    required bool isLoading,
    required VoidCallback onSend,
    required bool showPersistentSidebar,
  }) {
    final tabContent = TabBarView(
      children: [
        _buildHttpWorkspace(
          context: context,
          request: request,
          isLoading: isLoading,
          onSend: onSend,
        ),
        const WebSocketClientPanel(key: Key('screen_websocket_client')),
        const GraphQLClientTab(key: Key('screen_graphql_client')),
      ],
    );

    if (!showPersistentSidebar) {
      return tabContent;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(
          width: _sidebarWidth,
          child: HistoryPanel(showCloseButton: false),
        ),
        VerticalDivider(
          width: 1,
          thickness: 1,
          color: Theme.of(context).dividerColor,
        ),
        Expanded(child: tabContent),
      ],
    );
  }

  Widget _buildHttpWorkspace({
    required BuildContext context,
    required RequestModel request,
    required bool isLoading,
    required VoidCallback onSend,
  }) {
    final showProto = _showProto ??
        (request.protobuf != null ||
            request.bodyType == RequestBodyType.protobuf);
    final enabled = request.bodyType == RequestBodyType.protobuf ||
        request.protobuf?.decodeResponse == true;
    return KeyedSubtree(
        key: ValueKey(request.id),
        child: Column(children: [
          if (widget.isStandalone) const RequestTabs(),
          SizedBox(
              height: 40,
              child: Row(children: [
                const SizedBox(width: 10),
                if (widget.isStandalone ||
                    MediaQuery.sizeOf(context).width < 552)
                  const Flexible(child: EnvironmentSelector())
                else
                  const Flexible(child: WorkgroupSelector()),
                const SizedBox(width: 6),
                TextButton.icon(
                    key: const Key('protobuf_workbench_toggle'),
                    onPressed: () => setState(() => _showProto = !showProto),
                    icon: Icon(showProto ? Icons.arrow_back : Icons.data_object,
                        size: 16),
                    label: Text(showProto
                        ? 'HTTP'
                        : enabled
                            ? 'Protobuf •'
                            : 'Protobuf')),
                if (!showProto)
                  IconButton(
                      icon: Icon(
                          _fullResponse
                              ? Icons.close_fullscreen
                              : Icons.open_in_full,
                          size: 16),
                      tooltip:
                          AppLocalizations.of(context).translate('response'),
                      onPressed: () =>
                          setState(() => _fullResponse = !_fullResponse)),
              ])),
          Expanded(
              child: showProto
                  ? const ProtobufWorkbench()
                  : _buildStandardHttpWorkspace(
                      context: context,
                      request: request,
                      isLoading: isLoading,
                      onSend: onSend))
        ]));
  }

  Widget _buildStandardHttpWorkspace(
      {required BuildContext context,
      required RequestModel request,
      required bool isLoading,
      required VoidCallback onSend}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useSideBySide = constraints.maxWidth >= _responseAsideBreakpoint;
        final requestPane = _buildRequestPane(
          context: context,
          request: request,
          isLoading: isLoading,
          onSend: onSend,
        );
        final responsePane = _buildResponsePane(context);

        if (_fullResponse) return responsePane;
        final axis = useSideBySide ? Axis.horizontal : Axis.vertical;
        final size =
            useSideBySide ? constraints.maxWidth : constraints.maxHeight;
        final min = useSideBySide ? 350.0 : 210.0;
        final max = useSideBySide ? size - 360 : size - 290;
        final fraction = useSideBySide ? _across : _down;
        final pane = (size * fraction).clamp(min, max < min ? min : max);
        final split = Flex(
            direction: axis,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                  width: useSideBySide ? pane : null,
                  height: useSideBySide ? null : pane,
                  child: requestPane),
              MouseRegion(
                  cursor: useSideBySide
                      ? SystemMouseCursors.resizeColumn
                      : SystemMouseCursors.resizeRow,
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanUpdate: (d) => setState(() {
                            if (useSideBySide) {
                              _across = (pane + d.delta.dx) / size;
                            } else {
                              _down = (pane + d.delta.dy) / size;
                            }
                          }),
                      child: useSideBySide
                          ? const VerticalDivider(width: 8)
                          : const Divider(height: 8))),
              Expanded(child: responsePane)
            ]);
        return ColoredBox(
            color: _workspaceBackground(context),
            child: !useSideBySide && size < 540
                ? SingleChildScrollView(
                    child: SizedBox(height: 600, child: split))
                : split);
      },
    );
  }

  Widget _buildRequestPane({
    required BuildContext context,
    required RequestModel request,
    required bool isLoading,
    required VoidCallback onSend,
  }) {
    return Padding(
      padding: const EdgeInsets.all(AppTokens.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRequestToolbar(context, isLoading: isLoading, onSend: onSend),
          const SizedBox(height: 6),
          Expanded(child: _buildEditorTabs(request)),
        ],
      ),
    );
  }

  Widget _buildRequestToolbar(
    BuildContext context, {
    required bool isLoading,
    required VoidCallback onSend,
  }) {
    final tr = AppLocalizations.of(context).translate;
    return LayoutBuilder(builder: (context, c) {
      const method = MethodSelector(key: Key('selector_method'));
      final url = UrlInput(
          key: const Key('input_url_bar'),
          focusNode: _urlFocus,
          onSubmitted: onSend);
      final send = FilledButton.icon(
          key: const Key('send_http'),
          onPressed: isLoading
              ? ref.read(responseNotifierProvider.notifier).cancel
              : onSend,
          icon: Icon(isLoading ? Icons.stop : Icons.send, size: 16),
          label: Text(tr(isLoading ? 'cancel' : 'send')));
      final menu = PopupMenuButton<String>(
          tooltip: 'Request actions',
          onSelected: (action) {
            if (action == 'workflow') {
              addToWorkflow(context, ref, ref.read(requestNotifierProvider));
            }
            if (action == 'saveAs') saveDraft(context, ref, asCopy: true);
            if (action == 'import') _showImportDialog(context, ref);
            if (action == 'export') _showExportDialog(context, ref);
          },
          itemBuilder: (_) => [
                PopupMenuItem(
                    value: 'workflow', child: Text(tr('add_workflow'))),
                PopupMenuItem(value: 'saveAs', child: Text(tr('save_as'))),
                PopupMenuItem(value: 'import', child: Text(tr('import_curl'))),
                PopupMenuItem(value: 'export', child: Text(tr('export_curl'))),
              ]);
      if (c.maxWidth < 580) {
        return Column(children: [
          Row(children: [method, const Spacer(), send, menu]),
          const SizedBox(height: 4),
          url
        ]);
      }
      return Row(children: [
        method,
        const SizedBox(width: 8),
        Expanded(child: url),
        const SizedBox(width: 8),
        send,
        menu
      ]);
    });
  }

  Widget _buildEditorTabs(RequestModel request) {
    return DefaultTabController(
      length: 4,
      child: DecoratedBox(
        decoration: _panelDecoration(context),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Column(
              children: [
                _buildEditorHeader(),
                Divider(height: 1, color: Theme.of(context).dividerColor),
                Expanded(
                  child: TabBarView(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(AppTokens.s4),
                        child: KeyValueEditor(
                          items: request.params,
                          onUpdate: (idx, item) => ref
                              .read(requestNotifierProvider.notifier)
                              .updateParam(idx, item),
                          onRemove: (idx) => ref
                              .read(requestNotifierProvider.notifier)
                              .removeParam(idx),
                          onAdd: () => ref
                              .read(requestNotifierProvider.notifier)
                              .addParam(),
                          keyLabel: 'Parameter',
                        ),
                      ),
                      const AuthEditor(),
                      SingleChildScrollView(
                        padding: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AutoHeaderList(
                              autoHeaders:
                                  RequestHeaderBuilder.buildAutoHeaders(
                                      request),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppTokens.s4),
                              child: KeyValueEditor(
                                items: request.headers,
                                onUpdate: (idx, item) => ref
                                    .read(requestNotifierProvider.notifier)
                                    .updateHeader(idx, item),
                                onRemove: (idx) => ref
                                    .read(requestNotifierProvider.notifier)
                                    .removeHeader(idx),
                                onAdd: () => ref
                                    .read(requestNotifierProvider.notifier)
                                    .addHeader(),
                                keyLabel: 'Header',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const BodyEditor(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEditorHeader() {
    final l10n = AppLocalizations.of(context);
    final tabBar = TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      tabs: [
        Tab(text: l10n.translate('params')),
        Tab(text: l10n.translate('auth')),
        Tab(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.translate('headers')),
              const SizedBox(width: 4),
              const InfoButton(
                title: 'Headers',
                message:
                    'HTTP headers allow the client and the server to pass additional information with an HTTP request or response.\n\nCommon headers:\n- Content-Type: application/json\n- Authorization: Bearer <token>',
              ),
            ],
          ),
        ),
        Tab(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.translate('body')),
              const SizedBox(width: 4),
              const InfoButton(
                title: 'Request Body',
                message:
                    'The request body is used to send data to the server (e.g., in POST/PUT requests).\n\nSupported types:\n- JSON\n- Form Data\n- Raw Text\n- Binary',
              ),
            ],
          ),
        ),
      ],
    );

    return tabBar;
  }

  Widget _buildResponsePane(BuildContext context) {
    final r = ref.watch(requestNotifierProvider);
    final run = ref.watch(requestRunsProvider)[r.id];
    final stale = run != null &&
        (run.environment != ref.watch(activeEnvironmentIdProvider) ||
            jsonEncode(run.request.toJson()..remove('name')) !=
                jsonEncode(r.toJson()..remove('name')));
    return Padding(
        padding: const EdgeInsets.all(6),
        child: DecoratedBox(
            decoration: _panelDecoration(context),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                child: Column(children: [
                  if (run != null)
                    Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        color: stale
                            ? Theme.of(context).colorScheme.errorContainer
                            : null,
                        child: Text(
                            "${stale ? '${AppLocalizations.of(context).translate('stale')} · ' : ''}${TimeOfDay.fromDateTime(run.started).format(context)} · ${run.environmentName.isEmpty ? '—' : run.environmentName} · ${run.request.method} ${run.request.url.split('?').first}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600))),
                  const Expanded(child: ResponseViewer())
                ]))));
  }

  BoxDecoration _panelDecoration(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.10),
      theme.dividerColor,
    );

    return BoxDecoration(
      color: theme.colorScheme.surface,
      border: Border.all(color: borderColor),
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      boxShadow: theme.brightness == Brightness.light
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ]
          : const [],
    );
  }

  Color _workspaceBackground(BuildContext context) {
    final theme = Theme.of(context);
    return Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.025),
      theme.scaffoldBackgroundColor,
    );
  }

  void _showImportDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.translate('import_curl')),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration:
              const InputDecoration(hintText: 'Paste curl command here...'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.translate('cancel'))),
          ElevatedButton(
            onPressed: () {
              final model = CurlParser.parse(controller.text);
              if (model != null) {
                ref
                    .read(requestNotifierProvider.notifier)
                    .open(model, unsaved: true);
                Navigator.pop(context);
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Imported!')));
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invalid cURL')));
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext context, WidgetRef ref) {
    final request = ref.read(requestNotifierProvider);
    if (request.bodyType == RequestBodyType.protobuf) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Protobuf는 바이너리 내보내기를 사용하세요. 문자열 cURL 내보내기는 지원하지 않습니다.')));
      return;
    }
    final curl = CurlExporter.export(request);
    final controller = TextEditingController(text: curl);

    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.translate('export_curl')),
        content: TextField(
          controller: controller,
          maxLines: 5,
          readOnly: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.translate('close'))),
          ElevatedButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: curl));
              Navigator.pop(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Copied!')));
            },
            child: const Text('Copy'),
          ),
        ],
      ),
    );
  }
}

class _RequestSidebarDrawer extends StatelessWidget {
  final VoidCallback onClose;

  const _RequestSidebarDrawer({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: AppTokens.s2),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Close',
                        onPressed: onClose,
                      ),
                      const SizedBox(width: AppTokens.s1),
                      Text(
                        'Sidebar',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ],
                  ),
                  const TabBar(
                    tabs: [
                      Tab(text: 'Workspace'),
                      Tab(text: 'Explorer'),
                      Tab(text: 'History'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _WorkspaceSidebarOverview(onClose: onClose),
                const WorkgroupExplorer(),
                HistoryPanel(onClose: onClose),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceSidebarOverview extends StatelessWidget {
  final VoidCallback onClose;

  const _WorkspaceSidebarOverview({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppTokens.s3),
      children: [
        Text(
          'Explorer Preview',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        SizedBox(
          height: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            child: const WorkgroupExplorer(),
          ),
        ),
        const SizedBox(height: AppTokens.s4),
        Text(
          'Recent History',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        SizedBox(
          height: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            child: HistoryPanel(onClose: onClose, showCloseButton: false),
          ),
        ),
      ],
    );
  }
}
