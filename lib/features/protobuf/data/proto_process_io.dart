import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// One ordered queue, one outstanding wire request. A timed out process is discarded.
class ProtoProcess {
  Process? _process;
  String? _executable;
  StreamSubscription<List<int>>? _stdout;
  StreamSubscription<List<int>>? _stderr;
  Completer<Map<String, dynamic>>? _pending;
  String? _pendingId;
  int _sequence = 0;
  Future<void> _tail = Future.value();
  bool get connected => _process != null;

  Future<Map<String, dynamic>> call(
      String executable, String method, Map<String, dynamic> params) {
    final result = Completer<Map<String, dynamic>>();
    _tail = _tail.then((_) async {
      try {
        if (_executable != executable ||
            (_sequence >= 9900 &&
                (method == 'schema.register' || method == 'system.hello'))) {
          await close();
        }
        if (_process == null) await _start(executable);
        result.complete(await _send(method, params));
      } catch (e, st) {
        result.completeError(e, st);
      }
    });
    return result.future;
  }

  Future<void> _start(String executable) async {
    if (executable.trim().isEmpty) {
      throw StateError('Settings에서 Protobuf 엔진 실행 파일을 연결하세요.');
    }
    final process =
        await Process.start(executable, ['serve-stdio'], runInShell: false);
    _process = process;
    _executable = executable;
    _sequence = 0;
    final buffer = BytesBuilder(copy: false);
    void accept(List<int> line) {
      try {
        final response = jsonDecode(utf8.decode(line)) as Map<String, dynamic>;
        if (response['id'] != _pendingId) {
          throw const FormatException('IPC 응답 ID 불일치');
        }
        final pending = _pending;
        if (pending == null || pending.isCompleted) return;
        if (response['error'] != null) {
          pending.completeError(StateError(
              'Protobuf: ${response['error']['code']} · 스키마·타입·필드 값을 확인하세요.'));
        } else {
          pending
              .complete(Map<String, dynamic>.from(response['result'] as Map));
        }
      } catch (e, st) {
        if (_pending?.isCompleted == false) _pending!.completeError(e, st);
        // Invalid framing cannot safely be reused for a subsequent transaction.
        unawaited(close());
      }
    }

    _stdout = process.stdout.listen((chunk) {
      int start = 0;
      for (int i = 0; i <= chunk.length; i++) {
        if (i == chunk.length || chunk[i] == 10) {
          if (buffer.length + i - start > 16 * 1024 * 1024) {
            if (_pending?.isCompleted == false) {
              _pending!.completeError(StateError('IPC 응답 한도 16MiB 초과'));
            }
            unawaited(close());
            return;
          }
          if (i > start) buffer.add(chunk.sublist(start, i));
          if (i < chunk.length) accept(buffer.takeBytes());
          start = i + 1;
        }
      }
    }, onError: (Object error) {
      if (_pending?.isCompleted == false) _pending!.completeError(error);
    }, onDone: () {
      if (identical(_process, process)) {
        _process = null;
        if (_pending?.isCompleted == false) {
          _pending!
              .completeError(StateError('Protobuf 엔진 연결이 종료되었습니다. 다시 연결하세요.'));
        }
      }
    });
    // Drain diagnostics without recording payloads, paths or credentials.
    _stderr = process.stderr.listen((_) {});
    try {
      final hello = await _send('system.hello', {});
      final capabilities = (hello['capabilities'] as List?) ?? [];
      if (hello['protocolMajor'] != 1 ||
          !['descriptor', 'encode', 'decode'].every(capabilities.contains)) {
        throw StateError('지원하지 않는 Protobuf 엔진 protocol/capability');
      }
    } catch (_) {
      await close();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _send(
      String method, Map<String, dynamic> params) async {
    final id = 'apilens-${++_sequence}';
    final line = jsonEncode(
        {'id': id, 'protocolMajor': 1, 'method': method, 'params': params});
    if (utf8.encode(line).length > 16 * 1024 * 1024) {
      throw StateError('IPC 입력 한도 16MiB 초과');
    }
    _pendingId = id;
    final pending = _pending = Completer<Map<String, dynamic>>();
    try {
      _process!.stdin.writeln(line);
      await _process!.stdin.flush();
      return await pending.future.timeout(const Duration(seconds: 10));
    } on TimeoutException {
      await close();
      throw StateError('Protobuf 엔진 응답 시간 초과 · 다시 실행하세요. HTTP는 자동 재전송하지 않습니다.');
    } finally {
      if (identical(_pending, pending)) {
        _pending = null;
        _pendingId = null;
      }
    }
  }

  Future<void> close() async {
    final process = _process;
    _process = null;
    await _stdout?.cancel();
    await _stderr?.cancel();
    if (process != null) {
      process.stdin.close();
      process.kill();
      await process.exitCode.timeout(const Duration(seconds: 2), onTimeout: () {
        process.kill(ProcessSignal.sigkill);
        return -1;
      });
    }
  }
}
