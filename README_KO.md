# ApiLens: 통합 시각적 API 오케스트레이션 플랫폼

<div align="center">
  <img src="assets/apilens_icon.svg" alt="ApiLens Icon" width="128" />
  <br/>
  <h3>연결하고, 자동화하고, 시각화하세요.</h3>
  <p>REST, WebSocket, GraphQL 오케스트레이션을 위한 고성능 프리미엄 개발자 도구입니다.</p>
</div>

---

## 기능별 가이드

[한국어](docs/tutorials/ko.md) · [English](docs/tutorials/en.md) · [简体中文](docs/tutorials/zh.md)

## 요청에서 워크플로우까지

앱은 **요청** 화면에서 시작합니다. **대시보드**는 전체 워크그룹의 로컬 HTTP 실행 이력을 집계합니다. 기본 기간은 24시간이며 1시간과 7일도 선택할 수 있습니다. 로드 허브의 초기 화면은 샘플입니다.

**[기능별 가이드와 자막 영상 5편](docs/tutorials/ko.md)** · [대시보드 영상 보기](docs/tutorials/videos/dashboard-ko.mp4)

HTTP 탭별 응답을 비교하고 저장한 요청을 캔버스에 끌어 놓으세요. JSON 응답 필드를 다음 요청의 Bearer 인증에 연결할 수 있습니다. [단축키와 사용 예시](USER_GUIDE_KO.md)

## 🎯 프로젝트 목적

현대 소프트웨어 개발 환경에서 개발자들은 종종 파편화된 도구들을 번갈아 사용해야 합니다. REST를 위한 Postman, 자동화를 위한 커스텀 스크립트, 그리고 WebSocket이나 GraphQL을 위한 별도의 클라이언트들까지. **ApiLens**는 이러한 모든 도구들을 하나의 응집력 있는 경험으로 통합하기 위해 탄생했습니다.

우리의 목표는 **단순한 API 테스트와 복잡한 워크플로우 자동화 사이의 간극을 메우는 것**입니다. 실시간 피드백을 제공하는 노드 기반 시각적 에디터를 통해 ApiLens는 다음과 같은 가치를 제공합니다:
- **프로토콜 통합**: REST, WebSocket, GraphQL을 한 곳에서 관리합니다.
- **상용구 코드 제거**: 깨지기 쉬운 bash/python 테스트 스크립트를 견고한 시각적 로직으로 대체합니다.
- **가시성 확보**: 실시간 시각적 디버깅을 통해 데이터가 시스템을 어떻게 흐르는지 정확히 파악합니다.
- **개발 가속화**: 전문가용 커맨드 팔레트와 템플릿을 사용하여 그 어느 때보다 빠르게 작업합니다.

---

## ✨ 핵심 기능

### 🚀 진보된 오케스트레이션
- **시각적 워크플로우 에디터**: 노드 기반 인터페이스를 사용하여 복잡한 시퀀스(예: 인증 -> 토큰 획득 -> 웹소켓 연결)를 설계합니다.
- **실시간 시각적 디버깅**: 워크플로우 실행 과정을 실시간으로 지켜보세요. 성공한 경로는 **초록색**, 실패는 **빨간색**으로 변하며, 활성 노드는 **파란색** 글로우 효과와 함께 점멸합니다.
- **Timeout/Retry 정책**: HTTP, GraphQL, WebSocket 워크플로우 노드에 시도별 timeout, retry backoff, 재시도 상태 코드 규칙을 적용할 수 있습니다.
- **워크플로우 템플릿**: "인증 흐름", "CRUD 동기화", "GraphQL 탐색기" 등 미리 구축된 시나리오 라이브러리를 제공합니다.

### 🧭 Load Hub 분산 성능 테스트
- **원격 워크플로우 부하 실행**: 하나의 Workflow를 여러 원격 머신의 에이전트로 나누어 실행하는 LoadRunner 스타일 성능 테스트 흐름을 제공합니다.
- **원격 머신/에이전트 관제**: 머신 상태, 에이전트 heartbeat, capacity, 버전, 연결 품질, CPU, 메모리, disk I/O, network 사용량을 중앙에서 확인합니다.
- **실시간 지표 취합**: 에이전트가 집계한 `MetricWindowEvent`를 Load Hub에서 합산해 RPS, 오류율, p50/p90/p95/p99 latency를 보여줍니다.
- **에이전트 업그레이드 오케스트레이션**: drain, install, restart, health check, rollback 흐름으로 원격 에이전트를 단계적으로 업그레이드합니다.
- **Report/Export**: 실행 결과를 JSON, CSV, Markdown report로 내보낼 수 있습니다.

### 🛠 전문 개발자 도구
- **멀티 프로토콜 지원**: REST, WebSocket(서브프로토콜 지원), GraphQL(변수 및 인트로스펙션 지원)을 위한 풀기능 클라이언트를 제공합니다.
- **커맨드 팔레트 (Cmd+K)**: 수천 개의 요청과 워크플로우를 즉시 검색합니다. 키보드를 떠나지 않고 테마나 설정을 전환하세요.
- **OpenAPI / Swagger 가져오기**: 클릭 한 번으로 전체 API 명세를 가져올 수 있는 현대적인 필터링 시스템을 갖추고 있습니다.

### 💎 프리미엄 사용자 경험
- **글래스모피즘 UI**: Flutter로 구축된 화려하고 현대적인 인터페이스는 부드러운 60FPS 애니메이션과 정교한 다크 모드를 특징으로 합니다.
- **워크그룹 시스템**: 목록이 아닌 프로젝트 단위로 작업을 구성하세요. 환경과 공유 데이터를 격리하여 관리할 수 있습니다.
- **크로스 플랫폼**: macOS, Windows, Linux 및 웹 어디서나 실행됩니다.
- **견고한 UI 테스트**: 핵심 스크린(대시보드, 요청, 임포트)에 대한 자동화된 위젯 테스트로 UI 안정성을 보장합니다.

---

## 📖 사용 방법

### 1. 워크그룹으로 조직화하기
ApiLens는 **워크그룹**을 사용하여 프로젝트를 격리합니다.
- 사이드바의 **+** 아이콘을 클릭하여 첫 번째 프로젝트를 만드세요.
- **가져오기(Import)** 기능을 사용하여 기존 OpenAPI (Swagger) JSON/YAML 파일을 불러올 수 있습니다.

### 2. 첫 번째 요청 작성하기
- 상단 탭에서 프로토콜(REST/WS/GQL)을 선택합니다.
- URL과 파라미터를 입력합니다. ApiLens는 동적으로 해석되는 **템플릿 변수** `{{name}}`을 지원합니다.
- **전송(Send)**을 클릭하여 포맷팅된 응답, 헤더 및 실행 시간을 확인합니다.

### 3. 시각적 워크플로우 설계하기
- **워크플로우 탭**으로 이동합니다.
- 팔레트에서 노드를 드래그하여 캔버스에 배치합니다.
- 포트를 연결하여 로직 흐름을 정의합니다 (예: 로그인 노드의 `success` 출력을 조회 노드의 `input`에 연결).
- 불안정한 네트워크 호출에는 timeout/retry 정책을 설정하고, 복구 흐름이 필요하면 `failure` 포트를 연결합니다.
- **실행(Run)**을 클릭하여 시각적 디버깅 과정을 확인합니다.

### 4. Load Hub로 성능 테스트 관제하기
- 상단 내비게이션의 **Load Hub / 로드 허브** 탭으로 이동합니다.
- Machines와 Machine Health 탭에서 원격 머신, 에이전트 상태, CPU, 메모리, disk I/O, network 사용량을 확인합니다.
- Runs와 Metrics 탭에서 분산 실행 상태, RPS, 오류율, latency percentile을 모니터링합니다.
- Agent Updates 탭에서 원격 에이전트 업그레이드와 rollback 상태를 추적합니다.

### 5. 커맨드 팔레트로 효율성 극대화하기
- 언제 어디서든 **Cmd + K** (또는 **Ctrl + K**)를 누르세요.
- 특정 요청, 워크플로우 또는 앱 명령어를 입력하여 검색합니다.
- 방향키와 **Enter**를 사용하여 즉시 이동하세요.

---

## 🛠 기술 스택
- **프레임워크**: 고성능 멀티 플랫폼 UI를 위한 [Flutter](https://flutter.dev).
- **상태 관리**: 견고하고 반응적인 데이터 흐름을 위한 [Riverpod](https://riverpod.dev).
- **로컬 저장소**: 빠르고 암호화된 로컬 데이터를 위한 [Hive](https://pub.dev/packages/hive) 및 [Isar](https://isar.dev).
- **네트워킹**: 고급 프로토콜 처리를 위한 커스텀 인터셉터가 포함된 [Dio](https://pub.dev/packages/dio).

---

## 🚀 시작하기

### 📦 다운로드 (v1.0.0)
- **macOS**: [macOS용 ApiLens v1.0.0 다운로드 (.zip)](release/ApiLens_macOS_v1.0.0.zip)
- **기타 플랫폼**: 소스에서 직접 빌드 (설치 가이드 참조)

### 📖 가이드
- **설치 방법**: [전체 설치 가이드](docs/INSTALLATION_GUIDE_KO.md)
- **사용 방법**: [상세 사용 가이드](docs/USAGE_GUIDE_KO.md)
- **HTTP Protobuf**: [엔진 연결·요청/응답 사용 안내](docs/PROTOBUF_HTTP_GUIDE.ko.md) — 데스크톱 수동 실행 초기 구현
- **Load Hub 설계**: [원격 로드 러너 설계](docs/REMOTE_LOAD_RUNNER_DESIGN.ko.md)
- **Load Hub 운영**: [Load Hub 운영 가이드](docs/LOAD_HUB_OPERATIONS.ko.md)
- **Load Hub Docker 검증**: [testainers 검증 가이드](docs/LOAD_HUB_TESTCONTAINERS.ko.md)
- **원격 에이전트**: [원격 에이전트 설정 가이드](docs/REMOTE_AGENT_SETUP.ko.md)
- **테스트 서버**: [샘플 백엔드 구축 및 사용법](be_sample/README.md)
- **App Store 배포**: [App Store 출시 가이드](docs/APP_STORE_PUBLISH_GUIDE_KO.md)
- **직접 배포**: [실행 파일 직접 배포 가이드](docs/DIRECT_DISTRIBUTION_GUIDE_KO.md)
- **개발 가이드**: [개발자용 기술 가이드](docs/DEVELOP_GUIDE_KO.md)

### 🛠 로컬 개발
1. [Flutter](https://flutter.dev)가 설치되어 있는지 확인하세요.
2. 저장소를 클론하고 `flutter pub get`을 실행합니다.
3. `flutter run`으로 실행합니다.

---

## 🌍 관련 리소스
- **사용 가이드**: [상세 사용 가이드](docs/USAGE_GUIDE_KO.md)
- **Load Hub 문서**: [설계](docs/REMOTE_LOAD_RUNNER_DESIGN.ko.md), [운영](docs/LOAD_HUB_OPERATIONS.ko.md), [에이전트 설정](docs/REMOTE_AGENT_SETUP.ko.md), [Docker 검증](docs/LOAD_HUB_TESTCONTAINERS.ko.md)
- **기술 문서**: `docs/` 디렉토리에서 프로토콜별 가이드(GraphQL, WebSocket)를 확인하세요.

---
*다른 언어: [English](README.md) | [中文](README_CN.md)*
