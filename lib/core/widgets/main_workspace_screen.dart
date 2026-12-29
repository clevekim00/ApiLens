import '../../features/request/providers/request_provider.dart';
import '../../features/workflow_editor/presentation/widgets/workflow_actions.dart';
import '../../features/workgroup/application/workgroup_controller.dart';
import '../../features/workgroup/domain/models/workgroup_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_localizations.dart';
import '../ui/tokens/app_tokens.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/request/screens/request_screen.dart';

import '../../features/workflow_editor/presentation/workflow_editor_screen.dart';
import '../../features/import/presentation/screens/openapi_import_screen.dart';
import '../../features/remote_runner/presentation/screens/load_hub_screen.dart';
import '../../features/environments/widgets/environment_selector.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/workgroup/presentation/widgets/workgroup_explorer.dart';
import '../../features/history/widgets/history_panel.dart';
import '../../features/help/screens/help_screen.dart';
import '../services/tutorial_service.dart';
import '../services/data_initialization_service.dart';
import '../services/command_service.dart';
import '../../core/settings/settings_repository.dart';
import '../widgets/command_palette.dart';
import 'package:flutter/services.dart';
import '../services/navigation_provider.dart';

class MainWorkspaceScreen extends ConsumerStatefulWidget {
  const MainWorkspaceScreen({super.key});

  @override
  ConsumerState<MainWorkspaceScreen> createState() =>
      _MainWorkspaceScreenState();
}

class _MainWorkspaceScreenState extends ConsumerState<MainWorkspaceScreen> {
  final GlobalKey _keyRequests = GlobalKey();
  final GlobalKey _keyWorkflows = GlobalKey();
  final GlobalKey _keyImport = GlobalKey();
  final GlobalKey _keyExplorerAdd = GlobalKey();

  final _filter = TextEditingController();
  bool _collapsed = false;
  double _sidebarWidth = 264;
  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _http() {
    ref.read(clientProtocolProvider.notifier).state = ClientProtocol.http;
    ref.read(requestNotifierProvider.notifier).resetForNewRequest();
    ref.read(navigationProvider.notifier).setIndex(1);
  }

  Future<void> _create(String value) async {
    final nav = ref.read(navigationProvider.notifier);
    if (value == 'http') return _http();
    if (value == 'workflow') {
      nav.setIndex(2);
      await WorkflowActions.handleNew(context, ref);
    } else if (value == 'folder') {
      var name = '';
      final accepted = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('New folder'),
                  content:
                      TextField(autofocus: true, onChanged: (v) => name = v),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Create'))
                  ]));
      if (accepted == true && mounted && name.trim().isNotEmpty) {
        await ref
            .read(workgroupControllerProvider.notifier)
            .createGroup(name.trim(), WorkgroupType.requestCollection);
      }
    } else {
      ref.read(clientProtocolProvider.notifier).state =
          ClientProtocol.values.byName(value);
      nav.setIndex(1);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initCommands();
      _initOnboarding();
    });
  }

  void _initCommands() {
    final commandService = ref.read(commandServiceProvider.notifier);
    final nav = ref.read(navigationProvider.notifier);

    commandService.registerCommand(AppCommand(
      id: 'new_request',
      title: 'New HTTP Request',
      description: 'Create a new standalone REST request',
      icon: Icons.add_link_rounded,
      shortcut: '⌘ N',
      action: _http,
      tags: ['rest', 'api', 'http'],
    ));

    commandService.registerCommand(AppCommand(
      id: 'new_workflow',
      title: 'New Workflow',
      description: 'Create a new visual automation workflow',
      icon: Icons.account_tree_outlined,
      action: () => _create('workflow'),
      tags: ['automation', 'flow', 'visual'],
    ));

    commandService.registerCommand(AppCommand(
      id: 'import_openapi',
      title: 'Import OpenAPI / Swagger',
      description: 'Import API definitions from a file or URL',
      icon: Icons.import_export_rounded,
      action: () => nav.setIndex(3),
      tags: ['swagger', 'postman', 'import'],
    ));

    commandService.registerCommand(AppCommand(
      id: 'open_load_hub',
      title: 'Open Load Hub',
      description: 'Monitor distributed workflow load tests',
      icon: Icons.hub_outlined,
      action: () => nav.setIndex(4),
      tags: ['load', 'performance', 'remote', 'agent'],
    ));

    commandService.registerCommand(AppCommand(
      id: 'open_settings',
      title: 'Settings',
      description: 'Configure appearance, language, and proxy',
      icon: Icons.settings_outlined,
      action: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
      tags: ['config', 'theme', 'ui'],
    ));

    commandService.registerCommand(AppCommand(
      id: 'help_center',
      title: 'Help & Documentation',
      description: 'View guides and documentation',
      icon: Icons.help_outline,
      action: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const HelpScreen())),
      tags: ['guide', 'docs', 'support'],
    ));
  }

  void _initOnboarding() async {
    await ref.read(dataInitializationServiceProvider).initializeSampleData();
    if (!mounted) return;

    final settings = ref.read(settingsProvider);
    if (!settings.hasSeenTutorial) {
      AppTutorialService().showTutorial(
        context,
        keyRequests: _keyRequests,
        keyWorkflows: _keyWorkflows,
        keyImport: _keyImport,
        keyExplorerAdd: _keyExplorerAdd,
      );

      ref.read(settingsProvider.notifier).setHasSeenTutorial(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentIndex = ref.watch(navigationProvider);

    return CallbackShortcuts(
      bindings: {
        if (currentIndex == 1) ...{
          const SingleActivator(LogicalKeyboardKey.keyN, meta: true): _http,
          const SingleActivator(LogicalKeyboardKey.keyN, control: true): _http,
        },
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () {
          CommandPalette.show(context);
        },
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () {
          CommandPalette.show(context);
        },
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final showPersistentSidebar =
                constraints.maxWidth >= 900 && !_collapsed;

            return Column(
              children: [
                _buildTopNavigationBar(
                  context,
                  theme,
                  isDark,
                  currentIndex,
                  showSidebarButton: !showPersistentSidebar,
                ),
                Divider(height: 1, thickness: 1, color: theme.dividerColor),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showPersistentSidebar) ...[
                        SizedBox(
                            width: _sidebarWidth, child: _buildSidebar(theme)),
                        MouseRegion(
                            cursor: SystemMouseCursors.resizeColumn,
                            child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onHorizontalDragUpdate: (d) => setState(() =>
                                    _sidebarWidth = (_sidebarWidth + d.delta.dx)
                                        .clamp(220, 370)),
                                child: const SizedBox(
                                    width: 6,
                                    child: VerticalDivider(width: 1)))),
                      ],
                      Expanded(
                        child: IndexedStack(
                          index: currentIndex,
                          children: [
                            DashboardScreen(active: currentIndex == 0),
                            const RequestScreen(isStandalone: false),
                            const WorkflowEditorScreen(),
                            const OpenApiImportScreen(targetGroupId: 'root'),
                            LoadHubScreen.sample(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        drawer: LayoutBuilder(
          builder: (context, constraints) {
            final showPersistentSidebar =
                constraints.maxWidth >= 900 && !_collapsed;
            if (showPersistentSidebar) return const SizedBox.shrink();
            return Drawer(
              width: 280,
              child: _buildSidebar(theme),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopNavigationBar(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    int currentIndex, {
    required bool showSidebarButton,
  }) {
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
      color: theme.colorScheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 960;
          final veryCompact = constraints.maxWidth < 520;

          final logo = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                  key: const Key('btn_open_sidebar'),
                  tooltip: l10n.translate('explorer'),
                  icon: const Icon(Icons.view_sidebar_outlined, size: 19),
                  onPressed: () => MediaQuery.sizeOf(context).width < 900
                      ? Scaffold.of(context).openDrawer()
                      : setState(() => _collapsed = !_collapsed)),
              Icon(Icons.lens, color: theme.colorScheme.primary, size: 20),
              const SizedBox(width: AppTokens.s2),
              if (!compact)
                Text(
                  'ApiLens',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
            ],
          );

          final tabs = Row(
            children: [
              _buildNavTab(
                l10n.translate('dashboard'),
                0,
                theme,
                null,
                currentIndex,
              ),
              const SizedBox(width: AppTokens.s2),
              _buildNavTab(
                l10n.translate('requests'),
                1,
                theme,
                _keyRequests,
                currentIndex,
              ),
              const SizedBox(width: AppTokens.s2),
              _buildNavTab(
                l10n.translate('workflows'),
                2,
                theme,
                _keyWorkflows,
                currentIndex,
              ),
              const SizedBox(width: AppTokens.s2),
              _buildNavTab(
                l10n.translate('import'),
                3,
                theme,
                _keyImport,
                currentIndex,
              ),
              const SizedBox(width: AppTokens.s2),
              _buildNavTab(
                l10n.translate('load_hub'),
                4,
                theme,
                null,
                currentIndex,
              ),
            ],
          );

          final rightActions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!veryCompact) ...[
                SizedBox(
                  width: compact ? 120 : 160,
                  child: const EnvironmentSelector(),
                ),
                const SizedBox(width: AppTokens.s2),
              ],
              IconButton(
                  tooltip: '${l10n.translate("find_request")} (⌘K)',
                  icon: const Icon(Icons.search, size: 20),
                  onPressed: () => CommandPalette.show(context)),
              if (!compact) ...[
                IconButton(
                  tooltip: l10n.translate('help'),
                  icon: const Icon(Icons.help_outline, size: 20),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HelpScreen()),
                    );
                  },
                ),
                IconButton(
                  tooltip: l10n.translate('settings'),
                  icon: const Icon(Icons.settings_outlined, size: 20),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
              ] else
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz, size: 20),
                  tooltip: 'More',
                  onSelected: (value) {
                    if (value == 'help') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const HelpScreen()),
                      );
                    }
                    if (value == 'settings') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SettingsScreen()),
                      );
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'help', child: Text('Help')),
                    PopupMenuItem(value: 'settings', child: Text('Settings')),
                  ],
                ),
            ],
          );

          return Row(
            children: [
              logo,
              SizedBox(width: compact ? AppTokens.s3 : AppTokens.s6),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: tabs,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.s2),
              rightActions,
            ],
          );
        },
      ),
    );
  }

  Widget _buildNavTab(
      String label, int index, ThemeData theme, Key? key, int currentIndex) {
    final isSelected = currentIndex == index;
    final color = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return InkWell(
      key: key,
      onTap: () => ref.read(navigationProvider.notifier).setIndex(index),
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal:
                MediaQuery.sizeOf(context).width < 990 ? 5 : AppTokens.s3,
            vertical: AppTokens.s2),
        decoration: isSelected
            ? BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  width: 1,
                ),
              )
            : null,
        child: Text(
          label,
          key: index == 1
              ? const Key("menu_request")
              : index == 2
                  ? const Key("menu_workflow")
                  : index == 4
                      ? const Key("menu_load_hub")
                      : null,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: ColoredBox(
        color: theme.colorScheme.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTokens.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.folder_open,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppTokens.s2),
                      Text(
                        l10n.translate('explorer'),
                        style:
                            theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                      ),
                      const Spacer(),
                      PopupMenuButton<String>(
                          key: _keyExplorerAdd,
                          tooltip: l10n.translate('new'),
                          icon: const Icon(Icons.add_box_outlined, size: 18),
                          onSelected: _create,
                          itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'http', child: Text('HTTP / REST')),
                                PopupMenuItem(
                                    value: 'webSocket',
                                    child: Text('WebSocket')),
                                PopupMenuItem(
                                    value: 'graphQL', child: Text('GraphQL')),
                                PopupMenuItem(
                                    value: 'workflow', child: Text('Workflow')),
                                PopupMenuItem(
                                    value: 'folder', child: Text('Folder')),
                              ]),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s3),
              child: SizedBox(
                height: 38,
                child: TextField(
                  key: const Key('filter_requests'),
                  controller: _filter,
                  onChanged: (v) =>
                      ref.read(explorerFilterProvider.notifier).state = v,
                  decoration: InputDecoration(
                    hintText: l10n.translate('filter_requests'),
                    suffixIcon: ref.watch(explorerFilterProvider).isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              _filter.clear();
                              ref.read(explorerFilterProvider.notifier).state =
                                  '';
                            }),
                    prefixIcon: const Icon(Icons.filter_list, size: 16),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.s2),
            const Expanded(
              flex: 3,
              child: WorkgroupExplorer(),
            ),
            Divider(height: 1, thickness: 1, color: theme.dividerColor),
            Padding(
              padding: const EdgeInsets.all(AppTokens.s3),
              child: Text(
                l10n.translate('history'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const Expanded(
              flex: 2,
              child: HistoryPanel(showCloseButton: false),
            ),
          ],
        ),
      ),
    );
  }
}
