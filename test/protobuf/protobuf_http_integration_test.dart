import 'dart:io';
import 'package:apilens/core/network/api_service.dart';
import 'package:apilens/core/network/dio_client.dart';
import 'package:apilens/features/protobuf/application/proto_runtime.dart';
import 'package:apilens/features/protobuf/domain/protobuf_config.dart';
import 'package:apilens/features/request/models/request_model.dart';
import 'package:apilens/features/request/data/request_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  final engine = Platform.environment['PROTO_ASSIST_EXECUTABLE'];
  final descriptor = Platform.environment['PROTO_ASSIST_DESCRIPTOR'];
  final enabled = engine != null && descriptor != null;
  late Directory temp;
  late ProtoRuntime runtime;
  late ProtoSchema schema;
  late HttpServer server;
  late ApiService api;
  late RequestModel request;
  var requests = 0;
  late Uint8List observed;
  setUp(() async {
    if (!enabled) return;
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    temp = await Directory.systemTemp.createTemp('apilens-protobuf-test-');
    Hive.init(temp.path);
    runtime = ProtoRuntime();
    await runtime.connect(engine);
    schema = await runtime.importSchema(
        'echo.pb', await File(descriptor).readAsBytes(), 'test-group');
    api = ApiService(DioClient(), protoRuntime: runtime);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    requests = 0;
    server.listen((req) async {
      requests++;
      observed = Uint8List.fromList(
          await req.fold<List<int>>([], (a, b) => a..addAll(b)));
      req.response.headers.set('Content-Type', 'application/protobuf');
      switch (req.uri.path) {
        case '/error':
          req.response.statusCode = 400;
          req.response.add(await runtime.encode(schema.hash, 'test-group',
              'sample.v1.ApiError', '{"code":"BAD","message":"synthetic"}'));
          break;
        case '/html':
          req.response.statusCode = 500;
          req.response.headers.contentType = ContentType.html;
          req.response.write('<html>synthetic</html>');
          break;
        case '/invalid':
          req.response.add([0xff, 0xff]);
          break;
        case '/unknown':
          req.response.add([...observed, 0xa0, 0x06, 0x01]);
          break;
        case '/response':
          req.response.add(await runtime.encode(
              schema.hash,
              'test-group',
              'sample.v1.Echo',
              '{"text":"response","revision":"9007199254740993"}'));
          break;
        case '/json':
          req.response.headers.contentType = ContentType.json;
          req.response.write('{"ok":true}');
          break;
        case '/redirect':
          req.response.statusCode = 302;
          req.response.headers.set('Location', '/echo');
          break;
        case '/empty':
          break;
        case '/none':
          req.response.statusCode = 204;
          break;
        case '/large':
          req.response.add(Uint8List(protoMaxBytes + 1));
          break;
        case '/deflate':
          req.response.headers.set('Content-Encoding', 'deflate');
          req.response.add(zlib.encode(observed));
          break;
        case '/zipbomb':
          req.response.headers.set('Content-Encoding', 'gzip');
          req.response.add(gzip.encode(Uint8List(protoMaxBytes + 1)));
          break;
        case '/gzip':
          req.response.headers.set('Content-Encoding', 'gzip');
          req.response.add(gzip.encode(observed));
          break;
        default:
          req.response.add(observed);
      }
      await req.response.close();
    });
    request = RequestModel(
        id: 'echo',
        method: 'POST',
        groupId: 'test-group',
        url: 'http://127.0.0.1:${server.port}/echo',
        bodyType: RequestBodyType.protobuf,
        body:
            '{"text":"{{greeting}}","revision":"9007199254740993","payload":"AP+A","tags":["a"],"note":"","title":"x","labels":{"a":"b"},"child":{"name":"child"}}',
        protobuf: ProtobufConfig(
            schemaHash: schema.hash,
            requestType: 'sample.v1.Echo',
            successType: 'sample.v1.Echo',
            errorType: 'sample.v1.ApiError'));
  });
  tearDown(() async {
    if (!enabled) return;
    await server.close(force: true);
    await runtime.process.close();
    runtime.dispose();
    await Hive.close();
    await temp.delete(recursive: true);
    debugDefaultTargetPlatformOverride = null;
  });
  test(
      'actual stdio codec and HTTP binary preserve int64, bytes, nested and optional fields',
      () async {
    final result = await api.send(request, env: {'greeting': '안녕하세요'});
    expect(result.error, isNull);
    expect(result.decodeError, isNull);
    expect(result.statusCode, 200);
    expect(result.jsonBody['text'], '안녕하세요');
    expect(result.jsonBody['revision'], '9007199254740993');
    expect(result.jsonBody['payload'], 'AP+A');
    expect(result.jsonBody['note'], '');
    expect(result.jsonBody['child']['name'], 'child');
    expect(result.rawBodyBytes, orderedEquals(observed));
    expect(result.sizeBytes, observed.length);
    expect(requests, 1);
  },
      skip: !enabled
          ? 'Set PROTO_ASSIST_EXECUTABLE and PROTO_ASSIST_DESCRIPTOR'
          : false);
  test(
      'status-specific errors, HTML, malformed bytes and empty messages retain HTTP evidence',
      () async {
    for (final path in ['error', 'html', 'invalid', 'empty', 'none']) {
      final result = await api
          .send(request.copyWith(url: 'http://127.0.0.1:${server.port}/$path'));
      expect(result.error, isNull, reason: path);
      expect(result.rawBodyBytes, isNotNull);
      if (path == 'error') {
        expect(result.statusCode, 400);
        expect(result.jsonBody['code'], 'BAD');
      }
      if (path == 'html') {
        expect(result.statusCode, 500);
        expect(result.body, contains('synthetic'));
        expect(result.decodeError, isNotNull);
      }
      if (path == 'invalid') {
        expect(result.statusCode, 200);
        expect(result.decodeError, isNotNull);
        expect(result.rawBodyBytes, [0xff, 0xff]);
      }
      if (path == 'empty') {
        expect(result.jsonBody, <String, dynamic>{});
      }
      if (path == 'none') {
        expect(result.statusCode, 204);
        expect(result.decodeError, isNull);
      }
    }
  }, skip: !enabled);
  test(
      'preflight errors and cancellation never transmit; process restart recovers without resending',
      () async {
    final malformed = await api.send(request.copyWith(body: '{invalid'));
    expect(malformed.error, isNotNull);
    expect(requests, 0);
    final token = CancelToken()..cancel();
    await api.send(request, cancelToken: token);
    expect(requests, 0);
    await runtime.process.close();
    final result = await api.send(request);
    expect(result.jsonBody['revision'], '9007199254740993');
    expect(requests, 1);
  }, skip: !enabled);
  test(
      'gzip is decoded once, limits truncate, persisted request restores hash and types',
      () async {
    final gzipResult = await api
        .send(request.copyWith(url: 'http://127.0.0.1:${server.port}/gzip'));
    expect(gzipResult.decodeError, isNull);
    expect(gzipResult.jsonBody['revision'], '9007199254740993');
    final deflateResult = await api
        .send(request.copyWith(url: 'http://127.0.0.1:${server.port}/deflate'));
    expect(deflateResult.decodeError, isNull);
    expect(deflateResult.jsonBody['revision'], '9007199254740993');
    final zipBomb = await api
        .send(request.copyWith(url: 'http://127.0.0.1:${server.port}/zipbomb'));
    expect(zipBomb.truncated, true);
    expect(zipBomb.rawBodyBytes!.length, protoMaxBytes);
    final repo = RequestRepository();
    await repo.init();
    await repo.save(request);
    final restored = repo.getAll().single;
    expect(restored.toJson(), request.toJson());
    final again = await api.send(restored);
    expect(again.decodeError, isNull);
    final tooLarge = await api
        .send(request.copyWith(url: 'http://127.0.0.1:${server.port}/large'));
    expect(tooLarge.statusCode, 200);
    expect(tooLarge.truncated, true);
    expect(tooLarge.rawBodyBytes!.length, protoMaxBytes);
    expect(tooLarge.decodeError, contains('한도'));
  }, skip: !enabled);
  test(
      'mixed formats, GET responses, unknown fields and redirect preserve independent semantics',
      () async {
    final jsonRequest = await api.send(request.copyWith(
        bodyType: RequestBodyType.json,
        body: '{"ordinary":"json"}',
        url: 'http://127.0.0.1:${server.port}/response'));
    expect(jsonRequest.decodeError, isNull);
    expect(jsonRequest.jsonBody['text'], 'response');
    final get = await api.send(request.copyWith(
        method: 'GET',
        bodyType: RequestBodyType.none,
        url: 'http://127.0.0.1:${server.port}/response'));
    expect(get.decodeError, isNull);
    expect(get.jsonBody['revision'], '9007199254740993');
    final jsonResponse = await api.send(request.copyWith(
        protobuf: request.protobuf!.copyWith(decodeResponse: false),
        url: 'http://127.0.0.1:${server.port}/json'));
    expect(jsonResponse.jsonBody['ok'], true);
    final unknown = await api
        .send(request.copyWith(url: 'http://127.0.0.1:${server.port}/unknown'));
    expect(unknown.warnings, contains('UNKNOWN_FIELDS_PRESENT'));
    final beforeRedirect = requests;
    final redirect = await api.send(
        request.copyWith(url: 'http://127.0.0.1:${server.port}/redirect'));
    expect(redirect.statusCode, 302);
    expect(requests, beforeRedirect + 1);
  }, skip: !enabled);
  test(
      'concurrent codec transactions and schema import validation do not corrupt stored assets',
      () async {
    final results = await Future.wait(List.generate(
        3, (i) => api.send(request.copyWith(body: '{"text":"item-$i"}'))));
    for (var i = 0; i < results.length; i++) {
      expect(results[i].jsonBody['text'], 'item-$i');
    }
    final prepared = await runtime.prepareImport([schema.toJson()], 'imported');
    await runtime.saveImported(prepared);
    expect(runtime.schema(schema.hash, 'imported').types,
        contains('sample.v1.Echo'));
    await expectLater(
        runtime.prepareImport([
          {...schema.toJson(), 'hash': 'b' * 64}
        ], 'invalid'),
        throwsFormatException);
    expect(runtime.schemas.where((s) => s.groupId == 'invalid'), isEmpty);
  }, skip: !enabled);
}
