import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../features/request/models/request_model.dart';
import '../../features/protobuf/application/proto_runtime.dart';
import 'dio_client.dart';
import 'models/response_model.dart';
import '../utils/template_resolver.dart';
import 'request_header_builder.dart';

class ApiService {
  final DioClient _dioClient;
  final ProtoRuntime? protoRuntime;
  ApiService(this._dioClient, {this.protoRuntime});

  Future<ResponseModel> send(RequestModel req,
      {Map<String, String>? env,
      CancelToken? cancelToken,
      void Function(String)? onPhase}) async {
    final variables = env ?? {};
    final config = req.protobuf;
    final encodeProto = req.bodyType == RequestBodyType.protobuf;
    final decodeProto = config?.decodeResponse == true;
    final usesProto = encodeProto || decodeProto;
    Uint8List? received;
    Map<String, List<String>> receivedHeaders = {};
    int status = 0, duration = 0, encodeMs = 0, decodeMs = 0;
    String statusMessage = '';
    bool truncated = false;
    try {
      if (usesProto) {
        if (protoRuntime == null) throw StateError('Protobuf 엔진이 연결되지 않았습니다.');
        await protoRuntime!.initialize();
        await protoRuntime!.ensureReady();
        if (config == null) throw StateError('스키마와 메시지 타입을 선택하세요.');
        if (config.timeoutMs < 100 || config.timeoutMs > 60000) {
          throw StateError('Timeout은 100~60000ms입니다.');
        }
        if (decodeProto) {
          protoRuntime!.schema(
              config.responseSchemaHash ?? config.schemaHash, req.groupId);
          if (config.successType == null) throw StateError('성공 응답 타입을 선택하세요.');
        }
        if (encodeProto && ['GET', 'HEAD'].contains(req.method.toUpperCase())) {
          throw StateError('GET/HEAD의 Protobuf 본문은 지원하지 않습니다.');
        }
      }
      if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
      dynamic finalBody;
      if (encodeProto) {
        onPhase?.call('인코딩 중');
        final timer = Stopwatch()..start();
        finalBody = await protoRuntime!.encode(
            config!.schemaHash,
            req.groupId,
            config.requestType,
            TemplateResolver.resolve(req.body ?? '{}', variables));
        encodeMs = timer.elapsedMilliseconds;
      } else if (req.bodyType != RequestBodyType.none &&
          req.body?.isNotEmpty == true) {
        finalBody = TemplateResolver.resolve(req.body!, variables);
      }
      if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
      final headers = <String, String>{};
      void put(String key, String value) {
        headers.removeWhere(
            (existing, _) => existing.toLowerCase() == key.toLowerCase());
        headers[key] = value;
      }

      RequestHeaderBuilder.buildAutoHeaders(req).forEach(put);
      for (final h in req.headers) {
        if (h.isEnabled && h.key.isNotEmpty) {
          put(TemplateResolver.resolve(h.key, variables),
              TemplateResolver.resolve(h.value, variables));
        }
      }
      if (req.authData != null) {
        if (req.authType == AuthType.bearer) {
          put('Authorization',
              'Bearer ${TemplateResolver.resolve(req.authData!['token'] ?? '', variables)}');
        }
        if (req.authType == AuthType.basic) {
          final credentials =
              '${TemplateResolver.resolve(req.authData!['username'] ?? '', variables)}:${TemplateResolver.resolve(req.authData!['password'] ?? '', variables)}';
          put('Authorization',
              'Basic ${base64Encode(utf8.encode(credentials))}');
        }
        if (req.authType == AuthType.apiKey) {
          final key = req.authData!['key'] ?? '';
          if (key.isNotEmpty) {
            put(
                key,
                TemplateResolver.resolve(
                    req.authData!['value'] ?? '', variables));
          }
        }
      }
      final params = <String, dynamic>{};
      for (final p in req.params) {
        if (p.isEnabled && p.key.trim().isNotEmpty) {
          params[TemplateResolver.resolve(p.key, variables)] =
              TemplateResolver.resolve(p.value, variables);
        }
      }
      onPhase?.call('전송 중');
      final httpTimer = Stopwatch()..start();
      final response = await _dioClient.dio.request(
          TemplateResolver.resolve(req.url, variables),
          data: finalBody,
          queryParameters: params,
          cancelToken: cancelToken,
          options: Options(
              method: req.method,
              headers: headers,
              responseType:
                  usesProto ? ResponseType.stream : ResponseType.bytes,
              followRedirects: usesProto ? false : null,
              receiveTimeout:
                  usesProto ? Duration(milliseconds: config!.timeoutMs) : null,
              sendTimeout: usesProto
                  ? Duration(milliseconds: config!.timeoutMs)
                  : null));
      status = response.statusCode ?? 0;
      statusMessage = response.statusMessage ?? '';
      response.headers.forEach((key, values) => receivedHeaders[key] = values);
      if (response.data is ResponseBody) {
        final builder = BytesBuilder(copy: false);
        final encoding = response.headers
            .value(Headers.contentEncodingHeader)
            ?.toLowerCase()
            .trim();
        Stream<List<int>> stream = _boundedWire(
            (response.data as ResponseBody).stream, protoRuntime!.maxBytes);
        if (encoding == 'gzip') {
          stream = stream.transform(gzip.decoder);
        } else if (encoding == 'deflate') {
          stream = stream.transform(zlib.decoder);
        } else if (encoding != null &&
            encoding.isNotEmpty &&
            encoding != 'identity') {
          await (response.data as ResponseBody).stream.listen(null).cancel();
          throw StateError('지원하지 않는 Content-Encoding: $encoding');
        }
        final subscription = stream.listen(null);
        final done = Completer<void>();
        final limit = protoRuntime!.maxBytes;
        subscription.onData((chunk) {
          if (builder.length + chunk.length > limit) {
            final remaining = limit - builder.length;
            if (remaining > 0) builder.add(chunk.sublist(0, remaining));
            truncated = true;
            subscription.cancel();
            if (!done.isCompleted) done.complete();
          } else {
            builder.add(chunk);
          }
        });
        subscription.onError((Object e, StackTrace st) {
          if (e is _ReceiveLimitExceeded) {
            truncated = true;
            if (!done.isCompleted) done.complete();
          } else if (!done.isCompleted) {
            done.completeError(e, st);
          }
        });
        subscription.onDone(() {
          if (!done.isCompleted) done.complete();
        });
        try {
          await done.future.timeout(Duration(milliseconds: config!.timeoutMs));
        } finally {
          await subscription.cancel();
          received = builder.takeBytes();
        }
      } else if (response.data is List<int>) {
        received = Uint8List.fromList(response.data as List<int>);
      } else {
        received =
            Uint8List.fromList(utf8.encode(response.data?.toString() ?? ''));
      }
      duration = httpTimer.elapsedMilliseconds;
      if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
      if (truncated) {
        return ResponseModel(
            statusCode: status,
            statusMessage: statusMessage,
            headers: receivedHeaders,
            body: '',
            durationMs: duration,
            sizeBytes: received.length,
            rawBodyBytes: received,
            protobufResponse: decodeProto,
            truncated: true,
            decodeError: '응답 크기 한도 초과 · 부분 수신 · 해석하지 않았습니다.');
      }
      // Native automatic decompression is disabled. The stream path decodes
      // content exactly once with limits before and after decompression.
      if (!usesProto) {
        received = _decodeCompressedBytes(
            received, response.headers.value(Headers.contentEncodingHeader));
      }
      final mime =
          response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ??
              '';
      final textual = mime.contains('json') ||
          mime.contains('text/') ||
          mime.contains('html');
      final rawText = (!decodeProto || textual)
          ? utf8.decode(received, allowMalformed: true)
          : '';
      dynamic json;
      String? decodeError, messageType;
      List<String> warnings = [];
      if (!decodeProto || textual) {
        try {
          json = jsonDecode(rawText);
        } catch (_) {}
        if (decodeProto && received.isNotEmpty) {
          decodeError =
              '예상한 Protobuf와 응답 Content-Type이 다릅니다. 원본을 확인하거나 다시 해석하세요.';
        }
      } else if (status != 204 && req.method.toUpperCase() != 'HEAD') {
        messageType = status >= 200 && status < 300
            ? config!.successType
            : status >= 400 && status < 600
                ? config!.errorType
                : null;
        if (messageType != null) {
          onPhase?.call('응답 해석 중');
          final timer = Stopwatch()..start();
          try {
            final decoded = await protoRuntime!.decode(
                config!.responseSchemaHash ?? config.schemaHash,
                req.groupId,
                messageType,
                received);
            json = decoded.json;
            warnings = decoded.warnings;
          } catch (_) {
            decodeError = '응답 디코딩 실패 · 스키마·타입을 확인하세요. 원본은 보존되었습니다.';
          }
          decodeMs = timer.elapsedMilliseconds;
        } else {
          decodeError = '이 HTTP 상태에 연결된 응답 타입이 없습니다. Raw를 확인하세요.';
        }
      }
      if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
      return ResponseModel(
          statusCode: status,
          statusMessage: statusMessage,
          headers: receivedHeaders,
          body: rawText,
          jsonBody: json,
          durationMs: duration,
          sizeBytes: received.length,
          rawBodyBytes: received,
          protobufResponse: decodeProto,
          decodeError: decodeError,
          messageType: messageType,
          schemaHash: config?.responseSchemaHash ?? config?.schemaHash,
          warnings: warnings,
          encodeDurationMs: encodeMs,
          decodeDurationMs: decodeMs);
    } catch (e) {
      return ResponseModel(
          statusCode: status,
          statusMessage: statusMessage.isEmpty ? 'Error' : statusMessage,
          headers: receivedHeaders,
          body: '',
          durationMs: duration,
          sizeBytes: received?.length ?? 0,
          rawBodyBytes: received,
          error: e is DioException && CancelToken.isCancel(e)
              ? '요청이 취소되었습니다.'
              : e.toString(),
          protobufResponse: decodeProto,
          truncated: received != null);
    }
  }

  Stream<List<int>> _boundedWire(Stream<List<int>> source, int limit) async* {
    int size = 0;
    await for (final chunk in source) {
      size += chunk.length;
      if (size > limit) {
        final allowed = chunk.length - (size - limit);
        if (allowed > 0) yield chunk.sublist(0, allowed);
        throw const _ReceiveLimitExceeded();
      }
      yield chunk;
    }
  }

  Uint8List _decodeCompressedBytes(Uint8List bytes, String? encoding) {
    try {
      if (encoding?.contains('gzip') == true) {
        return Uint8List.fromList(gzip.decode(bytes));
      }
      if (encoding?.contains('deflate') == true) {
        return Uint8List.fromList(zlib.decode(bytes));
      }
    } catch (_) {}
    return bytes;
  }
}

class _ReceiveLimitExceeded implements Exception {
  const _ReceiveLimitExceeded();
}
