import 'package:dio/dio.dart';
import 'package:apilens/core/network/api_service.dart';
import 'package:apilens/core/network/dio_client.dart';
import 'package:apilens/core/network/models/response_model.dart';
import 'package:apilens/features/response/providers/response_provider.dart';
import 'package:apilens/features/history/providers/history_provider.dart';
import 'package:apilens/features/history/models/history_item.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:apilens/features/protobuf/presentation/protobuf_workbench.dart';
import 'package:apilens/features/protobuf/application/proto_runtime.dart';
import 'package:apilens/features/protobuf/domain/protobuf_config.dart';
import 'package:apilens/features/request/models/request_model.dart';
import 'package:apilens/features/request/providers/request_provider.dart';
import 'package:apilens/features/request/data/request_repository.dart';
import 'package:apilens/features/workgroup/data/workgroup_repository.dart';
import 'package:apilens/features/environments/providers/environment_provider.dart';
import 'package:apilens/features/environments/models/environment_item.dart';
import 'package:apilens/core/ui/theme/app_theme_dark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import '../mocks.dart';

class EmptyEnvironments extends EnvironmentList {
  @override
  Future<List<EnvironmentItem>> build() async => [];
}

class PreviewRuntime extends ProtoRuntime {
  @override
  bool get supported => true;
  @override
  Future<void> initialize() async {}
  @override
  List<ProtoSchema> get schemas => [
        const ProtoSchema(
            hash:
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            name: 'echo.pb',
            groupId: 'no-workgroup',
            descriptorBase64: '',
            types: ['sample.v1.Echo', 'sample.v1.ApiError'])
      ];
}

class MemoryHistory extends HistoryNotifier {
  HistoryItem? saved;
  @override
  Future<List<HistoryItem>> build() async => [];
  @override
  Future<void> addToHistory(HistoryItem item) async {
    saved = item;
  }
}

class RecordingApi extends ApiService {
  RequestModel? sent;
  RecordingApi() : super(DioClient());
  @override
  Future<ResponseModel> send(RequestModel req,
      {Map<String, String>? env,
      CancelToken? cancelToken,
      void Function(String)? onPhase}) async {
    sent = req;
    onPhase?.call('전송 중');
    return ResponseModel(
        statusCode: 200,
        statusMessage: 'OK',
        headers: const {},
        body: '',
        jsonBody: const {'text': 'synthetic-response'},
        durationMs: 1,
        sizeBytes: 2,
        rawBodyBytes: Uint8List.fromList([10, 0]),
        protobufResponse: true,
        messageType: 'sample.v1.Echo');
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    if (Platform.environment['CAPTURE_PROTO_UI'] == '1') {
      final bytes =
          await File('/System/Library/Fonts/Supplemental/Arial Unicode.ttf')
              .readAsBytes();
      for (final family in ['Ahem', 'Roboto', 'monospace']) {
        await (FontLoader(family)
              ..addFont(Future.value(ByteData.sublistView(bytes))))
            .load();
      }
    }
  });
  testWidgets(
      'four stages fit wide/narrow layouts; externally formatted JSON remains visible',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final width in [1440.0, 1040.0, 1039.0, 640.0, 639.0, 390.0]) {
      tester.view.physicalSize = Size(width, 1300);
      final runtime = PreviewRuntime();
      final container = ProviderContainer(overrides: [
        protoRuntimeProvider.overrideWith((ref) => runtime),
        workgroupRepositoryProvider
            .overrideWithValue(FakeWorkgroupRepository()),
        requestRepositoryProvider.overrideWithValue(FakeRequestRepository()),
        environmentListProvider.overrideWith(EmptyEnvironments.new),
      ]);
      container.read(requestNotifierProvider.notifier).restoreRequest(
          const RequestModel(
              id: 'test',
              groupId: 'no-workgroup',
              method: 'POST',
              url: 'https://example.com/api/echo',
              bodyType: RequestBodyType.protobuf,
              body: '{"text":"Hello, Protobuf","revision":"9007199254740993"}',
              protobuf: ProtobufConfig(
                  schemaHash:
                      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
                  requestType: 'sample.v1.Echo',
                  successType: 'sample.v1.Echo',
                  errorType: 'sample.v1.ApiError')));
      final boundary = GlobalKey();
      await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
              theme: AppThemeDark.themeData,
              home: Scaffold(
                  body: RepaintBoundary(
                      key: boundary, child: const ProtobufWorkbench())))));
      await tester.pumpAndSettle();
      expect(find.text('01 · 스키마'), findsOneWidget);
      expect(find.text('02 · 요청'), findsOneWidget);
      expect(find.text('03 · HTTP 대상'), findsOneWidget);
      expect(find.text('04 · 응답'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'width $width');
      if (width == 1440 && Platform.environment['CAPTURE_PROTO_UI'] == '1') {
        await tester.runAsync(() async {
          final image = await (boundary.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('docs/assets/protobuf/workbench-implemented.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
      container
          .read(requestNotifierProvider.notifier)
          .updateBody('{"text":"formatted"}');
      await tester.pump();
      expect(find.text('{"text":"formatted"}'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    }
  });
  testWidgets(
      'Send uses the shared request snapshot and presents decoded response while persisting binding history',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final api = RecordingApi();
    final history = MemoryHistory();
    final container = ProviderContainer(overrides: [
      protoRuntimeProvider.overrideWith((ref) => PreviewRuntime()),
      apiServiceProvider.overrideWith((ref) => api),
      historyNotifierProvider.overrideWith(() => history),
      workgroupRepositoryProvider.overrideWithValue(FakeWorkgroupRepository()),
      requestRepositoryProvider.overrideWithValue(FakeRequestRepository()),
      environmentListProvider.overrideWith(EmptyEnvironments.new),
    ]);
    container.read(requestNotifierProvider.notifier).restoreRequest(
        const RequestModel(
            id: 'send-test',
            url: 'https://example.com/api/echo',
            groupId: 'no-workgroup',
            method: 'POST',
            body: '{"text":"synthetic-request"}',
            bodyType: RequestBodyType.protobuf,
            protobuf: ProtobufConfig(
                schemaHash:
                    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
                requestType: 'sample.v1.Echo',
                successType: 'sample.v1.Echo')));
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ProtobufWorkbench()))));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('요청 보내기'));
    await tester.tap(find.text('요청 보내기'));
    await tester.pumpAndSettle();
    expect(api.sent?.protobuf?.requestType, 'sample.v1.Echo');
    expect(
        container.read(responseNotifierProvider).valueOrNull?.jsonBody['text'],
        'synthetic-response');
    expect(history.saved?.authJson, contains('sample.v1.Echo'));
    expect(find.textContaining('디코딩 완료'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });
}
