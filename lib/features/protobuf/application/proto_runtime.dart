import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../data/proto_process.dart';

const protoMaxBytes = 10 * 1024 * 1024;

class ProtoSchema {
  final String hash, name, groupId, descriptorBase64;
  final List<String> types;
  const ProtoSchema(
      {required this.hash,
      required this.name,
      required this.groupId,
      required this.descriptorBase64,
      required this.types});
  factory ProtoSchema.fromJson(Map<String, dynamic> j) => ProtoSchema(
      hash: j['hash'],
      name: j['name'],
      groupId: j['groupId'],
      descriptorBase64: j['descriptorBase64'] ?? '',
      types: List<String>.from(j['types'] ?? []));
  Map<String, dynamic> toJson({bool includeDescriptor = true}) => {
        'hash': hash,
        'name': name,
        'groupId': groupId,
        'types': types,
        if (includeDescriptor) 'descriptorBase64': descriptorBase64
      };
}

class ProtoDecoded {
  final dynamic json;
  final List<String> warnings;
  ProtoDecoded(this.json, this.warnings);
}

final protoRuntimeProvider = ChangeNotifierProvider<ProtoRuntime>((ref) {
  return ProtoRuntime();
});

/// App-owned schema bytes survive restarts; each operation registers/releases its
/// schema under a transaction queue, so engine eviction never races a decode.
class ProtoRuntime extends ChangeNotifier {
  final ProtoProcess process;
  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  ProtoRuntime({ProtoProcess? process}) : process = process ?? ProtoProcess();
  Box? _box;
  Future<void>? _initializing;
  Future<void> _tail = Future.value();
  String executable = '';
  String status = '연결 필요';
  int maxBytes = protoMaxBytes;
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);
  bool get connected => process.connected;
  List<ProtoSchema> get schemas => _box == null
      ? []
      : _box!.keys
          .where((k) => k.toString().startsWith('schema:'))
          .map((k) =>
              ProtoSchema.fromJson(Map<String, dynamic>.from(_box!.get(k))))
          .toList();

  Future<void> initialize() => _initializing ??= () async {
        _box = await Hive.openBox('protobuf_assets_v1');
        executable = _box!.get('executable', defaultValue: '') as String;
        notifyListeners();
      }();

  Future<T> _ordered<T>(Future<T> Function() operation) {
    final result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        result.complete(await operation());
      } catch (e, st) {
        result.completeError(e, st);
      }
    });
    return result.future;
  }

  Future<Map<String, dynamic>> _call(
      String method, Map<String, dynamic> params) async {
    if (!supported) throw UnsupportedError('Protobuf 실행은 데스크톱에서 사용할 수 있습니다.');
    return process.call(executable, method, params);
  }

  Future<void> connect(String path) => _ordered(() async {
        await initialize();
        await process.close();
        executable = path.trim();
        try {
          final hello = await _call('system.hello', {});
          maxBytes = (hello['maxBytes'] as int).clamp(1, protoMaxBytes);
          status = '연결됨 · v${hello['version']} · protocol 1';
          await _box!.put('executable', executable);
        } catch (_) {
          status = '연결 실패';
          rethrow;
        } finally {
          notifyListeners();
        }
      });

  Future<void> ensureReady() => _ordered(() async {
        await initialize();
        final hello = await _call('system.hello', {});
        maxBytes = (hello['maxBytes'] as int).clamp(1, protoMaxBytes);
        status = '연결됨 · v${hello['version']} · protocol 1';
        notifyListeners();
      });

  void checkSize(List<int> bytes) {
    if (bytes.length > maxBytes) {
      throw StateError('크기 한도 초과: ${bytes.length} B / $maxBytes B');
    }
  }

  ProtoSchema schema(String? hash, String? groupId) {
    final found = schemas.where(
        (s) => s.hash == hash && s.groupId == (groupId ?? 'no-workgroup'));
    if (found.isEmpty || found.first.descriptorBase64.isEmpty) {
      throw StateError('스키마가 없습니다. 동일 hash의 descriptor를 연결하세요.');
    }
    return found.first;
  }

  Future<T> _withSchema<T>(
      ProtoSchema schema, Future<T> Function(String) action) async {
    final bytes = base64Decode(schema.descriptorBase64);
    checkSize(bytes);
    final registered = await _call(
        'schema.register', {'descriptorBase64': schema.descriptorBase64});
    final id = registered['schemaId'] as String;
    try {
      return await action(id);
    } finally {
      // Do not start a new process merely to release a dead session's schema.
      if (process.connected) {
        try {
          await _call('schema.release', {'schemaId': id});
        } catch (_) {}
      }
      notifyListeners();
    }
  }

  Future<ProtoSchema> importSchema(
          String name, Uint8List bytes, String groupId) =>
      _ordered(() async {
        await initialize();
        checkSize(bytes);
        final candidate = ProtoSchema(
            hash: sha256.convert(bytes).toString(),
            name: name,
            groupId: groupId,
            descriptorBase64: base64Encode(bytes),
            types: const []);
        final types = await _withSchema(candidate, (id) async {
          final result = await _call('schema.listTypes', {'schemaId': id});
          return List<String>.from(result['types']);
        });
        final asset = ProtoSchema(
            hash: candidate.hash,
            name: name,
            groupId: groupId,
            descriptorBase64: candidate.descriptorBase64,
            types: types);
        await _box!.put('schema:$groupId:${asset.hash}', asset.toJson());
        notifyListeners();
        return asset;
      });

  Future<Uint8List> encode(
          String? hash, String? groupId, String? type, String json) =>
      _ordered(() async {
        await initialize();
        checkSize(utf8.encode(json));
        if (type == null || type.isEmpty) throw StateError('요청 메시지 타입을 선택하세요.');
        final protoJson = jsonDecode(json);
        return _withSchema(schema(hash, groupId), (id) async {
          final result = await _call('codec.encode',
              {'schemaId': id, 'messageType': type, 'protoJson': protoJson});
          final bytes = base64Decode(result['payloadBase64']);
          checkSize(bytes);
          return bytes;
        });
      });

  Future<ProtoDecoded> decode(
          String? hash, String? groupId, String type, Uint8List bytes) =>
      _ordered(() async {
        await initialize();
        checkSize(bytes);
        return _withSchema(schema(hash, groupId), (id) async {
          final result = await _call('codec.decode', {
            'schemaId': id,
            'messageType': type,
            'payloadBase64': base64Encode(bytes)
          });
          return ProtoDecoded(
              result['protoJson'], List<String>.from(result['warnings'] ?? []));
        });
      });

  Future<Map<String, dynamic>> inspect(
          String hash, String? groupId, String type) =>
      _ordered(() async {
        await initialize();
        return _withSchema(
            schema(hash, groupId),
            (id) => _call(
                'schema.inspectType', {'schemaId': id, 'messageType': type}));
      });

  Future<List<ProtoSchema>> prepareImport(
          List<dynamic> entries, String groupId) =>
      _ordered(() async {
        await initialize();
        final result = <ProtoSchema>[];
        int total = 0;
        for (final entry in entries) {
          final asset =
              ProtoSchema.fromJson(Map<String, dynamic>.from(entry as Map));
          if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(asset.hash)) {
            throw const FormatException('Invalid descriptor hash');
          }
          var types = asset.types;
          if (asset.descriptorBase64.isNotEmpty) {
            if (asset.descriptorBase64.length > ((maxBytes + 2) ~/ 3) * 4) {
              throw StateError('Descriptor 크기 한도 초과');
            }
            final bytes = base64Decode(asset.descriptorBase64);
            checkSize(bytes);
            total += bytes.length;
            if (total > 64 * 1024 * 1024 ||
                sha256.convert(bytes).toString() != asset.hash) {
              throw const FormatException('Descriptor hash/size 검증 실패');
            }
            types = await _withSchema(
                asset,
                (id) async => List<String>.from((await _call(
                    'schema.listTypes', {'schemaId': id}))['types']));
          }
          result.add(ProtoSchema(
              hash: asset.hash,
              name: asset.name,
              groupId: groupId,
              descriptorBase64: asset.descriptorBase64,
              types: types));
        }
        return result;
      });

  Future<void> saveImported(List<ProtoSchema> assets) async {
    await initialize();
    await _box!.putAll({
      for (final asset in assets)
        'schema:${asset.groupId}:${asset.hash}': asset.toJson()
    });
    notifyListeners();
  }

  Future<void> deleteSchema(String hash, String groupId) async {
    await initialize();
    await _box!.delete('schema:$groupId:$hash');
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(process.close());
    super.dispose();
  }
}
