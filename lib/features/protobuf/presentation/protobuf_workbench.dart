import 'proto_schema_manager.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/proto_runtime.dart';
import '../domain/protobuf_config.dart';
import 'proto_engine_settings.dart';
import '../../request/models/request_model.dart';
import '../../request/providers/request_provider.dart';

import '../../request/widgets/key_value_editor.dart';
import '../../request/widgets/auth_editor.dart';
import '../../request/widgets/auto_header_list.dart';
import '../../response/providers/response_provider.dart';
import '../../response/widgets/response_viewer.dart';

import '../../environments/providers/environment_provider.dart';
import '../../../core/network/request_header_builder.dart';
import '../../../core/utils/template_resolver.dart';
import '../../../core/network/models/response_model.dart';

class ProtobufWorkbench extends ConsumerStatefulWidget {
  const ProtobufWorkbench({super.key});
  @override
  ConsumerState<ProtobufWorkbench> createState() => _ProtobufWorkbenchState();
}

class _ProtobufWorkbenchState extends ConsumerState<ProtobufWorkbench> {
  bool _busy = false;
  String? _error;
  Uint8List? _preview;
  String? _previewSnapshot;
  ResponseModel? _reinterpreted;
  ResponseModel? _responseSource;
  final _responseKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      try {
        await ref.read(protoRuntimeProvider).initialize();
      } catch (e) {
        if (mounted) setState(() => _error = '$e');
      }
    });
  }

  RequestModel get request => ref.read(requestNotifierProvider);
  ProtobufConfig get config =>
      request.protobuf ?? const ProtobufConfig(decodeResponse: false);
  void update(ProtobufConfig value) => ref
      .read(requestNotifierProvider.notifier)
      .restoreRequest(request.copyWith(protobuf: value));
  Future<void> run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Map<String, String>> variables() async {
    final id = ref.read(activeEnvironmentIdProvider);
    final environments = await ref.read(environmentListProvider.future);
    final item = environments.where((e) => e.id == id).firstOrNull;
    return item == null
        ? {}
        : Map<String, String>.from(jsonDecode(item.variablesJson));
  }

  String snapshot(RequestModel r, Map<String, String> env) =>
      jsonEncode([r.toJson(), env]);
  Future<void> encode() => run(() async {
        final r = request;
        final env = await variables();
        final bytes = await ref.read(protoRuntimeProvider).encode(
            r.protobuf?.schemaHash,
            r.groupId,
            r.protobuf?.requestType,
            TemplateResolver.resolve(r.body ?? '{}', env));
        if (mounted) {
          setState(() {
            _preview = bytes;
            _previewSnapshot = snapshot(r, env);
          });
        }
      });
  Future<void> importSchema() => run(() async {
        final selection = await FilePicker.platform.pickFiles(
            withData: true,
            type: FileType.custom,
            allowedExtensions: ['pb', 'desc', 'protoset', 'bin']);
        if (selection == null) return;
        final file = selection.files.single;
        if (file.bytes == null) throw StateError('파일을 읽을 수 없습니다.');
        final asset = await ref.read(protoRuntimeProvider).importSchema(
            file.name, file.bytes!, request.groupId ?? 'no-workgroup');
        if (mounted) {
          update(config.copyWith(schemaHash: asset.hash, clearTypes: true));
        }
      });
  Widget field(String label, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(label), const SizedBox(height: 6), child]));
  Widget section(String title, Widget child) => Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        child
      ]));
  Widget select(String label, String? value, List<String> choices,
      ValueChanged<String?> changed,
      {bool optional = false}) {
    final selected = choices.contains(value) ? value : null;
    final dropdown = DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: selected,
        key: ValueKey('$label:$selected:${choices.join(',')}'),
        hint: Text(
            value != null && selected == null ? '타입 누락 · 다시 선택하세요' : '선택하세요'),
        items: [
          if (optional) const DropdownMenuItem(value: '', child: Text('미지정')),
          ...choices.map((t) => DropdownMenuItem(
              value: t,
              child: Tooltip(
                  message: t,
                  child: Text(
                      label.contains('스키마') || label == 'Descriptor set'
                          ? (ref
                                  .read(protoRuntimeProvider)
                                  .schemas
                                  .where((s) => s.hash == t)
                                  .firstOrNull
                                  ?.name ??
                              t)
                          : t,
                      overflow: TextOverflow.ellipsis))))
        ],
        onChanged: _busy ? null : changed);
    return field(
        label,
        Row(children: [
          Expanded(child: dropdown),
          if (label.contains('타입'))
            IconButton(
                tooltip: '메시지 타입 검색',
                onPressed: _busy
                    ? null
                    : () async {
                        final text = TextEditingController();
                        final selection = await showDialog<String>(
                            context: context,
                            builder: (context) => StatefulBuilder(
                                builder: (context, redraw) => AlertDialog(
                                        title: Text(label),
                                        content: SizedBox(
                                            width: 600,
                                            height: 400,
                                            child: Column(children: [
                                              TextField(
                                                  controller: text,
                                                  autofocus: true,
                                                  decoration:
                                                      const InputDecoration(
                                                          labelText:
                                                              '패키지·메시지 이름 검색'),
                                                  onChanged: (_) =>
                                                      redraw(() {})),
                                              Expanded(
                                                  child: ListView(
                                                      children: choices
                                                          .where((t) => t
                                                              .toLowerCase()
                                                              .contains(text
                                                                  .text
                                                                  .toLowerCase()))
                                                          .map((t) => ListTile(
                                                              title: Text(t),
                                                              onTap: () =>
                                                                  Navigator.pop(
                                                                      context,
                                                                      t)))
                                                          .toList())),
                                            ])),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('닫기'))
                                        ])));
                        text.dispose();
                        if (selection != null && mounted) changed(selection);
                      },
                icon: const Icon(Icons.search)),
        ]));
  }

  Widget input(String label, String value, ValueChanged<String> changed,
          {int lines = 1, String? hint}) =>
      field(
          label,
          _WorkbenchInput(
              key: ValueKey('$label:${request.id}'),
              value: value,
              lines: lines,
              hint: hint,
              changed: changed));

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(requestNotifierProvider);
    final runtime = ref.watch(protoRuntimeProvider);
    final response = ref.watch(responseNotifierProvider);
    final env = ref.watch(activeEnvironmentIdProvider);
    final environments = ref.watch(environmentListProvider).valueOrNull;
    Map<String, String> envValues = {};
    try {
      final item = environments?.where((e) => e.id == env).firstOrNull;
      if (item != null) {
        envValues = Map<String, String>.from(jsonDecode(item.variablesJson));
      }
    } catch (_) {}
    final currentPreview = _previewSnapshot == snapshot(r, envValues);
    final c = r.protobuf ?? const ProtobufConfig(decodeResponse: false);
    final schemas = runtime.schemas
        .where((s) => s.groupId == (r.groupId ?? 'no-workgroup'))
        .toList();
    final selected = schemas.where((s) => s.hash == c.schemaHash).firstOrNull;
    final responseSchema = schemas
        .where((s) => s.hash == (c.responseSchemaHash ?? c.schemaHash))
        .firstOrNull;
    final types = selected?.types ?? <String>[];
    final notifier = ref.read(requestNotifierProvider.notifier);
    final loading = response.isLoading;
    final requiresEncode = r.bodyType == RequestBodyType.protobuf;
    final canSend = sendIssue(r) == null &&
        runtime.supported &&
        !_busy &&
        !loading &&
        (!requiresEncode ||
            (selected != null && types.contains(c.requestType))) &&
        (!c.decodeResponse ||
            (responseSchema != null &&
                responseSchema.types.contains(c.successType)));
    final schemaPanel = section(
        '01 · 스키마',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!runtime.supported) const Text('데스크톱에서 Protobuf 변환을 사용할 수 있습니다.'),
          select('Descriptor set', c.schemaHash,
              schemas.map((s) => s.hash).toList(), (value) {
            update(c.copyWith(schemaHash: value, clearTypes: true));
          }),
          Text(selected == null
              ? 'imports를 포함한 .pb / .desc / .protoset을 불러오세요.'
              : '${selected.name} · ${selected.types.length} types · ${selected.hash.substring(0, 12)}'),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
                onPressed: _busy || !runtime.supported ? null : importSchema,
                icon: const Icon(Icons.upload_file),
                label: const Text('스키마 불러오기')),
            TextButton(
                onPressed: () =>
                    showProtoSchemas(context, r.groupId ?? 'no-workgroup'),
                child: const Text('관리')),
            TextButton(
                onPressed: () => update(c.copyWith(clearSchema: true)),
                child: const Text('스키마 연결 해제')),
            TextButton(
                onPressed: () => showProtoEngineSettings(context),
                child: Text(runtime.status)),
            if (selected != null && c.requestType != null)
              TextButton(
                  onPressed: () => run(() async {
                        final info = await runtime.inspect(
                            selected.hash, r.groupId, c.requestType!);
                        if (context.mounted) {
                          await showDialog<void>(
                              context: context,
                              builder: (context) => AlertDialog(
                                      title: Text(c.requestType!),
                                      content: SizedBox(
                                          width: 550,
                                          child: SingleChildScrollView(
                                              child: SelectableText(
                                                  const JsonEncoder.withIndent(
                                                          '  ')
                                                      .convert(info)))),
                                      actions: [
                                        TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('닫기'))
                                      ]));
                        }
                      }),
                  child: const Text('필드 보기')),
          ]),
        ]));
    final requestPanel = section(
        '02 · 요청',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          field(
              '요청 형식',
              DropdownButtonFormField<RequestBodyType>(
                  initialValue: r.bodyType,
                  key: ValueKey(r.bodyType),
                  isExpanded: true,
                  items: RequestBodyType.values
                      .map((t) => DropdownMenuItem(
                          value: t, child: Text(t.name.toUpperCase())))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) notifier.updateBodyType(v);
                  })),
          if (requiresEncode)
            select('요청 메시지 타입', c.requestType, types,
                (v) => update(c.copyWith(requestType: v))),
          if (r.bodyType != RequestBodyType.none)
            input(requiresEncode ? 'ProtoJSON' : 'Body', r.body ?? '',
                notifier.updateBody,
                lines: 10),
          if (requiresEncode) ...[
            Wrap(spacing: 8, children: [
              FilledButton.tonal(
                  onPressed: _busy || !runtime.supported ? null : encode,
                  child: const Text('인코딩')),
              OutlinedButton(
                  onPressed: _busy || selected == null
                      ? null
                      : () => offlineDecode(selected),
                  child: const Text('Base64 디코딩')),
              TextButton(
                  onPressed: _busy ? null : exportBinaryCurl,
                  child: const Text('Binary + cURL 내보내기')),
              TextButton(
                  onPressed: () => run(() async {
                        final formatted = const JsonEncoder.withIndent('  ')
                            .convert(jsonDecode(request.body ?? '{}'));
                        notifier.updateBody(formatted);
                        setState(() {});
                      }),
                  child: const Text('JSON 정렬')),
            ]),
            const SizedBox(height: 12),
            const Text('Protobuf · Base64 (읽기 전용 인코딩 결과)'),
            Container(
                padding: const EdgeInsets.all(12),
                constraints: const BoxConstraints(maxHeight: 100),
                child: SingleChildScrollView(
                    child: SelectableText(_preview == null
                        ? '인코딩 결과가 여기에 표시됩니다.'
                        : base64Encode(_preview!)))),
            if (_preview != null)
              Text(currentPreview
                  ? '인코딩 완료 · ${_preview!.length} B'
                  : '이전 인코딩 결과 · 다시 인코딩 필요'),
            const Text('HTTP 전송 시 현재 ProtoJSON을 다시 인코딩합니다.',
                style: TextStyle(fontSize: 12)),
          ],
        ]));
    final httpPanel = section(
        '03 · HTTP 대상',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          select('메서드', r.method, [
            'GET',
            'POST',
            'PUT',
            'PATCH',
            'DELETE',
            'HEAD',
            'OPTIONS'
          ], (v) {
            if (v != null) {
              notifier.updateMethod(v);
              if (v == 'GET' || v == 'HEAD') {
                notifier.updateBodyType(RequestBodyType.none);
              }
            }
          }),
          input('대상 URL', r.url, notifier.updateUrl,
              hint: 'https://example.com/api/echo'),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Protobuf 응답 해석'),
              value: c.decodeResponse,
              onChanged: (v) => update(c.copyWith(decodeResponse: v))),
          if (c.decodeResponse) ...[
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('응답에 다른 스키마 사용'),
                value: c.responseSchemaHash != null,
                onChanged: (v) => update(v
                    ? c.copyWith(responseSchemaHash: c.schemaHash)
                    : c.copyWith(clearResponseSchema: true))),
            if (c.responseSchemaHash != null)
              select(
                  '응답 스키마',
                  c.responseSchemaHash,
                  schemas.map((s) => s.hash).toList(),
                  (v) => update(c.copyWith(responseSchemaHash: v))),
            select('성공 응답 · 2xx', c.successType, responseSchema?.types ?? [],
                (v) => update(c.copyWith(successType: v))),
            select(
                '오류 응답 · 4xx / 5xx',
                c.errorType,
                responseSchema?.types ?? [],
                (v) => update(c.copyWith(errorType: v, clearError: v == '')),
                optional: true),
          ],
          SizedBox(
              height: 245,
              child: DefaultTabController(
                  length: 3,
                  child: Column(children: [
                    const TabBar(tabs: [
                      Tab(text: 'Headers'),
                      Tab(text: 'Auth'),
                      Tab(text: 'Params')
                    ]),
                    Expanded(
                        child: TabBarView(children: [
                      SingleChildScrollView(
                          child: Column(children: [
                        AutoHeaderList(
                            autoHeaders:
                                RequestHeaderBuilder.buildAutoHeaders(r)),
                        KeyValueEditor(
                            items: r.headers,
                            onUpdate: notifier.updateHeader,
                            onRemove: notifier.removeHeader,
                            onAdd: notifier.addHeader,
                            keyLabel: 'Header')
                      ])),
                      const SingleChildScrollView(child: AuthEditor()),
                      SingleChildScrollView(
                          child: KeyValueEditor(
                              items: r.params,
                              onUpdate: notifier.updateParam,
                              onRemove: notifier.removeParam,
                              onAdd: notifier.addParam)),
                    ])),
                  ]))),
          input('Timeout · ms (100~60000)', '${c.timeoutMs}', (v) {
            final n = int.tryParse(v);
            if (n != null) update(c.copyWith(timeoutMs: n));
          }),
          if (!canSend && !loading)
            Text(sendIssue(r) ?? '스키마·필수 타입·데스크톱 지원 상태를 확인하세요.'),
          FilledButton.icon(
              onPressed: canSend
                  ? () async {
                      setState(() => _reinterpreted = null);
                      await ref
                          .read(responseNotifierProvider.notifier)
                          .sendRequest();
                      if (context.mounted &&
                          MediaQuery.sizeOf(context).width < 1000 &&
                          _responseKey.currentContext != null) {
                        await Scrollable.ensureVisible(
                            _responseKey.currentContext!,
                            duration: const Duration(milliseconds: 250));
                      }
                    }
                  : null,
              icon: const Icon(Icons.send),
              label: Text(loading
                  ? ref.watch(protobufExecutionPhaseProvider)
                  : '요청 보내기')),
          if (loading)
            TextButton(
                onPressed: () =>
                    ref.read(responseNotifierProvider.notifier).cancel(),
                child: const Text('Cancel')),
        ]));
    final lastRequest = ref.watch(lastExecutedRequestProvider);
    final staleResponse = lastRequest != null &&
        jsonEncode(lastRequest.toJson()) != jsonEncode(r.toJson());
    final source = response.valueOrNull;
    if (!identical(source, _responseSource)) {
      _responseSource = source;
      _reinterpreted = null;
    }
    return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('HTTP Protobuf',
                            style: Theme.of(context).textTheme.titleLarge),
                      ]),
                  const SizedBox(height: 16),
                  schemaPanel,
                  if (_error != null)
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error))),
                  if (_busy) const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                  if (constraints.maxWidth >= 1000)
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: requestPanel),
                          const SizedBox(width: 16),
                          Expanded(child: httpPanel)
                        ])
                  else ...[requestPanel, const SizedBox(height: 16), httpPanel],
                  const SizedBox(height: 16),
                  section(
                      '04 · 응답',
                      Column(
                          key: _responseKey,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (source?.rawBodyBytes != null &&
                                !source!.truncated)
                              Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => reinterpret(source, schemas),
                                      child: const Text('타입 변경 후 다시 해석'))),
                            if (staleResponse)
                              const Text('이전 설정으로 실행한 결과 · 현재 편집 내용과 다릅니다.'),
                            if (loading && source != null)
                              const Text('이전 응답 · 새 요청 처리 중'),
                            SizedBox(
                                height: 420,
                                child:
                                    ResponseViewer(response: _reinterpreted)),
                          ])),
                ])));
  }

  Future<void> exportBinaryCurl() => run(() async {
        final r = request;
        final env = await variables();
        final bytes = await ref.read(protoRuntimeProvider).encode(
            r.protobuf?.schemaHash,
            r.groupId,
            r.protobuf?.requestType,
            TemplateResolver.resolve(r.body ?? '{}', env));
        final path = await FilePicker.platform.saveFile(
            dialogTitle: '인코딩한 요청 바이너리 저장',
            fileName: 'request.bin',
            bytes: bytes);
        if (path == null || !mounted) return;
        String quote(String value) => "'${value.replaceAll("'", "'\\''")}'";
        final uri = Uri.parse(TemplateResolver.resolve(r.url, env));
        final params = Map<String, String>.from(uri.queryParameters);
        for (final p in r.params) {
          if (p.isEnabled && p.key.isNotEmpty) {
            params[TemplateResolver.resolve(p.key, env)] =
                TemplateResolver.resolve(p.value, env);
          }
        }
        final url = uri
            .replace(queryParameters: params.isEmpty ? null : params)
            .toString();
        final command =
            'curl -X ${quote(r.method)} -H ${quote("Content-Type: application/protobuf")} --data-binary @${quote(path)} ${quote(url)}';
        if (!mounted) return;
        await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
                    title: const Text('Binary + cURL'),
                    content: SizedBox(
                        width: 640,
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text(
                              '바이너리가 저장되었습니다. 인증·사용자 헤더는 이 명령에 포함하지 않았습니다. 필요하면 직접 추가하세요.'),
                          SelectableText(command),
                        ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('닫기')),
                      TextButton(
                          onPressed: () =>
                              Clipboard.setData(ClipboardData(text: command)),
                          child: const Text('명령 복사'))
                    ]));
      });

  Future<void> offlineDecode(ProtoSchema schema) async {
    final text = TextEditingController();
    String? type = config.requestType;
    String result = 'Base64를 입력하고 메시지 타입을 선택하세요.';
    String? decodedJson;
    bool busy = false;
    await showDialog<void>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, redraw) => AlertDialog(
                  title: const Text('오프라인 Base64 디코딩'),
                  content: SizedBox(
                      width: 640,
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: type,
                            hint: const Text('메시지 타입'),
                            items: schema.types
                                .map((t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(t,
                                        overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged:
                                busy ? null : (v) => redraw(() => type = v)),
                        TextField(
                            controller: text,
                            minLines: 3,
                            maxLines: 6,
                            decoration:
                                const InputDecoration(labelText: 'Base64')),
                        const SizedBox(height: 16),
                        SelectableText(result),
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: busy || decodedJson == null
                            ? null
                            : () async {
                                final approved = await showDialog<bool>(
                                    context: context,
                                    builder: (confirmContext) => AlertDialog(
                                            title: const Text('요청 본문에 적용'),
                                            content: SingleChildScrollView(
                                                child: SelectableText(
                                                    '현재 본문\n${request.body ?? ""}\n\n대체할 본문\n$decodedJson')),
                                            actions: [
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          confirmContext,
                                                          false),
                                                  child: const Text('취소')),
                                              FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          confirmContext, true),
                                                  child: const Text('적용'))
                                            ]));
                                if (approved == true && mounted) {
                                  ref
                                      .read(requestNotifierProvider.notifier)
                                      .updateBody(decodedJson!);
                                  if (context.mounted) Navigator.pop(context);
                                }
                              },
                        child: const Text('요청 본문에 적용')),
                    TextButton(
                        onPressed: busy ? null : () => Navigator.pop(context),
                        child: const Text('닫기')),
                    FilledButton(
                        onPressed: busy || type == null
                            ? null
                            : () async {
                                redraw(() => busy = true);
                                try {
                                  if (text.text.length >
                                      ((protoMaxBytes + 2) ~/ 3) * 4) {
                                    throw StateError('Base64 크기 한도 초과');
                                  }
                                  final decoded = await ref
                                      .read(protoRuntimeProvider)
                                      .decode(
                                          schema.hash,
                                          request.groupId,
                                          type!,
                                          base64Decode(text.text.trim()));
                                  result = const JsonEncoder.withIndent('  ')
                                      .convert(decoded.json);
                                  decodedJson = result;
                                } catch (e) {
                                  result = '$e';
                                  decodedJson = null;
                                }
                                if (context.mounted) redraw(() => busy = false);
                              },
                        child: const Text('디코딩'))
                  ],
                )));
    text.dispose();
  }

  Future<void> reinterpret(ResponseModel source, List<ProtoSchema> schemas) =>
      run(() async {
        String? hash = source.schemaHash ?? config.schemaHash;
        String? type;
        final selection = await showDialog<(String, String)>(
            context: context,
            builder: (context) => StatefulBuilder(builder: (context, redraw) {
                  final schema =
                      schemas.where((s) => s.hash == hash).firstOrNull;
                  return AlertDialog(
                      title: const Text('수신한 원본 다시 해석'),
                      content: SizedBox(
                          width: 550,
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            DropdownButtonFormField<String>(
                                initialValue: schema?.hash,
                                isExpanded: true,
                                hint: const Text('스키마'),
                                items: schemas
                                    .map((s) => DropdownMenuItem(
                                        value: s.hash, child: Text(s.name)))
                                    .toList(),
                                onChanged: (v) => redraw(() {
                                      hash = v;
                                      type = null;
                                    })),
                            DropdownButtonFormField<String>(
                                key: ValueKey(hash),
                                isExpanded: true,
                                hint: const Text('메시지 타입'),
                                items: (schema?.types ?? <String>[])
                                    .map((t) => DropdownMenuItem(
                                        value: t,
                                        child: Text(t,
                                            overflow: TextOverflow.ellipsis)))
                                    .toList(),
                                onChanged: (v) => redraw(() => type = v)),
                            const Text('HTTP를 다시 호출하지 않습니다. 요청 설정은 변경하지 않습니다.'),
                          ])),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('취소')),
                        FilledButton(
                            onPressed: hash == null || type == null
                                ? null
                                : () => Navigator.pop(context, (hash!, type!)),
                            child: const Text('다시 해석'))
                      ]);
                }));
        if (selection == null) return;
        final decoded = await ref.read(protoRuntimeProvider).decode(
            selection.$1, request.groupId, selection.$2, source.rawBodyBytes!);
        if (mounted) {
          setState(() => _reinterpreted = ResponseModel(
              statusCode: source.statusCode,
              statusMessage: source.statusMessage,
              headers: source.headers,
              body: source.body,
              jsonBody: decoded.json,
              durationMs: source.durationMs,
              sizeBytes: source.sizeBytes,
              rawBodyBytes: source.rawBodyBytes,
              protobufResponse: true,
              messageType: selection.$2,
              schemaHash: selection.$1,
              warnings: decoded.warnings));
        }
      });
}

class _WorkbenchInput extends StatefulWidget {
  final String value;
  final int lines;
  final String? hint;
  final ValueChanged<String> changed;
  const _WorkbenchInput(
      {super.key,
      required this.value,
      required this.lines,
      this.hint,
      required this.changed});
  @override
  State<_WorkbenchInput> createState() => _WorkbenchInputState();
}

class _WorkbenchInputState extends State<_WorkbenchInput> {
  late final TextEditingController controller =
      TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(covariant _WorkbenchInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value) controller.text = widget.value;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
      controller: controller,
      minLines: widget.lines,
      maxLines: widget.lines,
      decoration: InputDecoration(
          hintText: widget.hint, border: const OutlineInputBorder()),
      style: widget.lines > 1
          ? const TextStyle(fontFamily: 'monospace', fontSize: 14)
          : null,
      onChanged: widget.changed);
}
