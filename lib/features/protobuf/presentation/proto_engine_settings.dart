import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/proto_runtime.dart';

class ProtoEngineSettings extends ConsumerStatefulWidget {
  const ProtoEngineSettings({super.key});
  @override
  ConsumerState<ProtoEngineSettings> createState() =>
      _ProtoEngineSettingsState();
}

class _ProtoEngineSettingsState extends ConsumerState<ProtoEngineSettings> {
  final _path = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final runtime = ref.read(protoRuntimeProvider);
    try {
      await runtime.initialize();
      if (mounted) setState(() => _path.text = runtime.executable);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final runtime = ref.watch(protoRuntimeProvider);
    return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Protobuf Engine',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (!runtime.supported)
            const Text('Protobuf 변환은 데스크톱에서 사용할 수 있습니다.')
          else ...[
            Text(runtime.status),
            const Text(
                'mj_proto_assist의 proto-assist 실행 파일을 선택하세요. JVM과 배포 디렉터리가 필요합니다.'),
            TextField(
                controller: _path,
                decoration: InputDecoration(
                    labelText: 'Engine executable',
                    suffixIcon: IconButton(
                        tooltip: '실행 파일 선택',
                        icon: const Icon(Icons.folder_open),
                        onPressed: _busy
                            ? null
                            : () async {
                                final selection =
                                    await FilePicker.platform.pickFiles();
                                if (selection?.files.single.path != null &&
                                    mounted) {
                                  setState(() => _path.text =
                                      selection!.files.single.path!);
                                }
                              }))),
            const SizedBox(height: 12),
            FilledButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() {
                          _busy = true;
                          _error = null;
                        });
                        try {
                          await runtime.connect(_path.text);
                        } catch (e) {
                          if (mounted) setState(() => _error = '$e');
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                icon: const Icon(Icons.power),
                label: Text(_busy ? '연결 중…' : '연결 테스트 / 재연결')),
            Text('본문 한도: ${runtime.maxBytes} B · protocol major 1'),
            if (_error != null)
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ]));
  }
}

Future<void> showProtoEngineSettings(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
            title: const Text('엔진 연결'),
            content: const SizedBox(
                width: 600,
                child: SingleChildScrollView(child: ProtoEngineSettings())),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('닫기'))
            ]));
