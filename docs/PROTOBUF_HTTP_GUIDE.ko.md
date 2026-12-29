# HTTP Protobuf 사용 안내

## 준비

ApiLens 데스크톱과 `mj_proto_assist` CLI 배포 디렉터리, 해당 엔진을 실행할 JDK가 필요하다. Kotlin 서버나 React 웹 샘플 서버는 실행하지 않아도 된다. ApiLens가 stdio 변환 엔진을 실행하며 대상 HTTP 요청은 Dio로 직접 전송한다.

참조 프로젝트에서 CLI를 준비한다.

```sh
cd ../mj_proto_assist
./gradlew :cli:installDist
```

ApiLens의 Settings → Protobuf Engine에서 `cli/build/install/proto-assist/bin/proto-assist` 실행 파일을 지정하고 **연결 테스트 / 재연결**을 누른다. Windows는 해당 배포의 실행 방식 검증이 추가로 필요하다. `lib/` 등 CLI 배포 디렉터리 전체를 유지한다.

## 요청 보내기

1. 사용할 Workgroup에서 HTTP 요청을 열고 **Protobuf**를 선택한다. 화면 전환 자체는 본문 형식과 응답 해석 설정을 변경하지 않는다.
2. **01 스키마**에서 imports를 포함한 FileDescriptorSet을 불러온다. `.pb`, `.desc`, `.protoset`, `.bin`을 선택할 수 있으며 내용은 엔진에서 검증한다. `.proto` 직접 컴파일은 제공하지 않는다.
3. **02 요청**에서 형식을 **PROTOBUF**로 바꾸고 요청 메시지 타입을 명시적으로 선택한다. ProtoJSON을 작성한다. int64는 문자열, bytes는 Base64 문자열로 작성한다.
4. **03 HTTP 대상**에서 메서드와 URL을 지정한다. 바이너리 응답을 받을 때는 **Protobuf 응답 해석**을 켜고 성공 응답 타입과 필요한 경우 오류 응답 타입을 선택한다. Headers/Auth/Params와 환경변수는 기존 ApiLens 편집기를 사용한다.
5. **인코딩**은 오프라인 확인용이다. **요청 보내기**를 누르면 현재 ProtoJSON을 다시 인코딩해 바이너리로 전송한다. Base64 문자열을 HTTP 본문으로 보내지 않는다.
6. **04 응답**에서 JSON / Raw / Headers를 확인한다. Raw에서 Base64·Hex·원본 바이너리 저장을 제공한다. 미리보기는 처음 32KiB이며 원본 복사·저장은 전체 수신값이다.

합성 샘플은 `mj_proto_assist/examples/echo.pb`와 `sample.v1.Echo`를 사용한다.

```json
{
  "text": "Hello, Protobuf",
  "revision": "9007199254740993",
  "payload": "AP+A"
}
```

대상 서버는 참조 프로젝트의 `python3 scripts/example_server.py`로 실행한다. POST URL은 `http://127.0.0.1:8787/echo`, 요청과 성공 응답 타입은 `sample.v1.Echo`다. 실제 서비스 인증정보를 사용하지 않는다.

## 변환·응답 동작

- 요청 형식과 응답 형식은 독립적이다. JSON→Protobuf, Protobuf→JSON, GET/HEAD→Protobuf 응답을 설정할 수 있다. GET/HEAD 본문은 None을 사용한다.
- 2xx는 성공 타입, 4xx/5xx는 오류 타입으로 해석한다. 오류 타입 미지정, 3xx, 해석 실패는 Raw로 확인한다. Protobuf 경로는 redirect를 자동 추적하지 않는다.
- HTTP 상태와 디코딩 오류를 구분한다. 해석 실패해도 수신 bytes·상태·헤더를 유지한다. JSON/HTML 응답은 텍스트로 표시하고 기대 형식 불일치를 알린다.
- **타입 변경 후 다시 해석**은 이미 받은 bytes만 사용하며 HTTP를 재전송하거나 저장 요청 설정을 바꾸지 않는다.
- **Base64 디코딩**은 별도 오프라인 창에서 수행한다. HTTP 결과를 덮어쓰지 않는다. 요청에 적용할 때만 본문 대체를 확인한다.
- 엔진은 순차 큐를 사용한다. 취소된 실행은 후속 HTTP를 시작하지 않으며 HTTP 취소가 서버의 이미 수행한 작업을 되돌리지는 않는다.
- 최대 본문은 10MiB 또는 엔진이 광고한 더 작은 한도다. IPC JSON Lines는 16MiB로 제한한다. 수신 한도 초과 시 부분 응답으로 표시하고 디코딩·전체 원본 저장을 하지 않는다.

## 저장·공유

요청 저장 시 편집용 ProtoJSON·스키마 hash·타입을 보존한다. descriptor는 Workgroup별 앱 로컬 Hive 저장소에 보관한다. 프로세스 ID나 외부 파일 경로만으로 스키마를 참조하지 않는다.

히스토리는 기존 Isar 구조를 유지하면서 `authJson.requestSnapshot`에 요청 형식·바인딩·원문을 포함한다. 구버전 항목은 기존 방식으로 복원한다. 치환된 환경변수나 수신 바이너리를 자동 영구 저장하지 않는다. 기존 인증정보 저장 정책은 유지된다.

Explorer의 **Schemas**에서 타입과 저장 요청 참조를 확인한다. 현재 편집 중이거나 저장 요청이 참조하는 스키마는 삭제할 수 없다. 타입/스키마 선택을 해제하거나 요청을 정리한 뒤 삭제한다. 과거 히스토리만 참조하는 descriptor를 삭제하면 재실행 시 다시 연결해야 할 수 있다.

Workgroup 내보내기는 v2 형식이며 **스키마 참조만 포함** 또는 **descriptor 원본도 포함**을 선택한다. v1 가져오기를 유지한다. 원본 없는 가져오기는 스키마 누락 상태이며 동일 hash의 descriptor를 불러오면 연결된다. 원본을 포함한 가져오기는 먼저 엔진 연결이 필요하고 hash·파싱·타입을 검증한다. v2를 모르는 구버전 앱과의 호환성은 제공하지 않는다.

**Binary + cURL 내보내기**는 인코딩한 파일과 `--data-binary @파일` 명령을 만든다. 인증·사용자 헤더는 명령에 자동 포함하지 않으며 안내에 따라 직접 추가한다. 일반 문자열 cURL 내보내기는 Protobuf에서 차단한다.

## 지원 경계와 검증

HTTP 수동 실행용 초기 구현이다. Workflow 실행, Load Hub agent codec, gRPC, WebSocket 바이너리, `.proto` 컴파일, 웹 codec은 포함하지 않는다. Windows/Linux 설치 패키지 검증과 macOS의 서명·sandbox 안에서 외부 JVM을 실행하는 배포 검증은 별도 필요하다. 기존 sandbox 설정은 변경하지 않았다.

검증된 경로는 실제 `mj_proto_assist`와 Dart/Dio/Flutter 테스트를 통한 HTTP 왕복이다. macOS debug 앱 빌드도 확인했다. 설치된 macOS 앱의 외부 JVM 연결까지 수동 UI 검증을 완료했다는 의미는 아니다.

2026-11-01 검증 결과: 전체 Flutter 테스트 80개 통과, `APILENS_DOCKER_TESTS=1`이 필요한 기존 Docker 테스트 1개는 건너뛰었다. 실제 엔진 테스트는 건너뛰지 않고 수행했다. 정적 분석은 경고·오류 없이 통과했다. UI 테스트의 Send 연결은 테스트 응답을 사용하고, 별도 엔진 통합 테스트가 실제 HTTP bytes 왕복을 검증한다.

실제 엔진 통합 테스트:

```sh
PROTO_ASSIST_EXECUTABLE="$PWD/../mj_proto_assist/cli/build/install/proto-assist/bin/proto-assist" \
PROTO_ASSIST_DESCRIPTOR="$PWD/../mj_proto_assist/examples/echo.pb" \
flutter test --no-pub test/protobuf
```

환경변수가 없으면 실제 엔진 테스트만 건너뛰고 모델·저장·UI 테스트는 실행한다. 실행 파일·descriptor는 테스트 전용 합성 샘플만 사용한다.
