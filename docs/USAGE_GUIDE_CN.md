# ApiLens 사용 가이드

본 문서는 **ApiLens**의 인터페이스 설명과 자동화 워크플로우를 생성, 설정, 실행하는 방법을 안내합니다.

## 从请求到工作流

启动后默认显示**请求**页面。仪表板和 Load Hub 默认显示示例数据。

1. 输入 URL 并发送。每个 HTTP 标签页分别保留草稿和响应。修改请求或切换环境后，原响应会标记为旧版本。
2. 保存时填写名称并选择工作组。**另存为**会新建副本。圆点表示有未保存的修改，关闭时需要确认。退出前请保存。
3. 将已保存的请求拖到工作流画布，或通过请求的 **⋯** 菜单添加。节点独立于原请求。暂不支持复制 Basic 认证及使用 Protobuf 转换的请求。
4. 点击 JSON 标量字段旁的连接图标，命名为 `accessToken` 并选择下一个请求，即可设置 `Authorization: Bearer {{vars.accessToken}}`。每次运行都会重新提取。字段缺失或值为对象、数组时，提取失败。

macOS 使用 **⌘**，Windows 和 Linux 使用 **Ctrl**。

| 按键 | 操作 |
| --- | --- |
| N / W | 新建 HTTP 标签页 / 关闭标签页 |
| L / Enter | 定位到 URL / 发送 |
| S / Shift+S | 保存 / 另存为 |
| K / F | 搜索请求、工作流和命令 / 搜索响应正文 |

拖动分隔线可调整面板大小。从历史记录恢复时会打开新标签页。打开 Protobuf 编辑器不会自动启用解码。用 `{{env.api}}` 引用当前环境变量，用 `{{node.<id>.response.body.users[0].id}}` 引用前序响应。分享前请检查请求头和正文中的凭据。

## 빠르게 둘러보기 (Quick Tour)

화면은 크게 6가지 영역으로 구성됩니다:

1. **仪表板**显示示例指标。
2.  **导航栏 (Top Bar)**: 在仪表板、请求 (Requests)、工作流 (Workflows)、导入 (Import) 和 Load Hub 之间快速切换。
3.  **资源管理器 (Explorer)**: 按工作组和文件夹管理您的请求。
4.  **画布 (Canvas)**: 设计工作流的无限工作空间。
5.  **Load Hub**: 管理远程机器和远程代理的分布式性能测试控制台。
6.  **Command Palette (Cmd + K)**: 快速搜索和执行应用命令。

## 첫 번째 워크플로우 만들기

### 1. 새 워크플로우 시작
*   상단 바의 워크플로우 이름을 클릭하여 메뉴를 엽니다.
*   **New Workflow**를 선택합니다 (단축키: `Cmd/Ctrl + N`).

### 2. 노드 추가
*   **Node Palette**에서 **Start** 노드를 캔버스로 드래그합니다. (모든 흐름의 시작점입니다).
*   **HTTP** 노드와 **End** 노드도 드래그하여 배치합니다.

### 3. 노드 연결
*   `Start` 노드의 **Output Port** (오른쪽 점)를 클릭 또는 드래그합니다. "Connection Mode" 메시지가 나타납니다.
*   `HTTP` 노드의 **Input Port** (왼쪽 점)를 클릭하면 선이 연결됩니다.
*   동일한 방식으로 `HTTP` 노드의 출력을 `End` 노드의 입력에 연결합니다.

### 4. HTTP 요청 설정
*   캔버스에서 **HTTP Node**를 클릭하여 선택합니다.
*   우측 **Inspector Panel**에서 다음을 설정합니다:
    *   **Method**: `GET` 선택.
    *   **URL**: 테스트 API 입력 (예: `https://jsonplaceholder.typicode.com/todos/1`).
    *   **Headers/Body**: 테스트를 위해 비워둡니다.

## 템플릿 변수 사용 (Using Templates)

`{{ }}` 문법을 사용하여 노드 간에 데이터를 동적으로 전달할 수 있습니다.

*   **노드 응답 참조**: 이전 노드의 실행 결과를 가져옵니다.
    *   문법: `{{node.<node_id>.response.body.<field>}}`
    *   예시: `{{node.http_1.response.body.title}}`
*   **환경 변수** (추후 지원 예정):
    *   문법: `{{env.API_KEY}}`

## 워크플로우 실행 (Running)

1.  상단 메뉴의 **Run** 버튼을 누르거나 `Cmd/Ctrl + Enter`를 입력합니다.
2.  `Start` 노드부터 순차적으로 실행됩니다.
3.  **시각적 피드백**:
    *   실행 중인 노드: **파란색** 발광.
    *   성공한 노드: **초록색** 테두리.
    *   실패한 노드: **빨간색** 테두리.
4.  **로그 확인**: 하단 패널을 열어 각 단계의 요청/응답 상세 내용을 확인합니다.

## Load Hub로 분산 성능 테스트하기

Load Hub는 하나의 Workflow를 여러 원격 에이전트에 shard 단위로 나누어 실행하고, 실시간 성능 지표를 한 화면에서 취합합니다.

*   **Load Hub 열기**: 상단 `Load Hub` 탭, hub 아이콘, 또는 `Open Load Hub` 명령을 사용합니다.
*   **Machines**: 원격 머신의 admin state, agent heartbeat, version, capacity를 확인합니다.
*   **Machine Health**: agent heartbeat로 들어온 CPU, memory, disk I/O, network 상태를 확인합니다.
*   **Runs / Metrics**: shard lifecycle, RPS, 오류율, p50/p90/p95/p99 latency를 확인합니다.
*   **Agent Updates**: drain, install, restart, health check, rollback 진행 상태를 추적합니다.
*   **Reports**: 완료된 run을 JSON, CSV, Markdown으로 내보냅니다.

자세한 내용은 [Load Hub 운영 가이드](LOAD_HUB_OPERATIONS.ko.md)와 [원격 에이전트 설정 가이드](REMOTE_AGENT_SETUP.ko.md)를 참고하세요.

## 저장 및 불러오기

*   **Save**: `Menu -> Save` (`Cmd/Ctrl + S`) 변경 사항을 로컬에 저장합니다.
*   **Open**: `Menu -> Open` (`Cmd/Ctrl + O`) 저장된 목록을 불러옵니다.
*   **Export JSON**: 워크플로우 구조를 JSON 텍스트로 클립보드에 복사합니다.
*   **Import JSON**: 텍스트로 된 JSON 구조를 붙여넣어 워크플로우를 복원합니다.

## 조건 분기 (Condition Node)

**Condition** 노드를 사용하여 참/거짓 분기를 처리합니다:

1.  Condition 노드를 추가합니다.
2.  Inspector에서 **Expression**을 설정합니다.
    *   예시: `{{node.http_1.response.statusCode}} == 200`
3.  **True** 포트를 성공 경로에 연결합니다.
4.  **False** 포트를 실패/에러 처리 경로에 연결합니다.

## 웹 사용자 팁 (Tips for Web)

### CORS 문제
웹 브라우저에서 실행 시 HTTP 요청이 즉시 네트워크 에러로 실패한다면?
*   **CORS (Cross-Origin Resource Sharing)** 정책 때문일 가능성이 높습니다. 브라우저는 허용되지 않은 외부 서버로의 요청을 차단합니다.
*   **해결책**: CORS 프록시 서비스를 사용하거나, 백엔드 서버가 `localhost` 출처를 허용하도록 설정해야 합니다.

### 성능
*   로그에 매우 큰 JSON 응답이 남을 경우 UI가 일시적으로 느려질 수 있습니다.

## 자주 묻는 질문 (FAQ)

**Q: 워크플로우가 중간에 멈춥니다.**
A: 연결이 끊긴 구간이 없는지 확인하세요. 예를 들어 Condition 노드의 False 경로가 연결되지 않았는데 조건이 거짓이 되면 실행이 중단됩니다.

**Q: 파일은 어디에 저장되나요?**
A: 앱 내부 데이터베이스(Hive)에 자동 저장됩니다. 안전한 백업이나 공유를 위해서는 "Export JSON" 기능을 사용하세요.

**Q: 반복문(Loop)이 가능한가요?**
A: 단순한 순환 연결은 가능하지만, 무한 루프에 대한 보호 장치가 아직 없습니다. 주의해서 사용하세요.

## 웹소켓 자동화 (WebSocket Automation)

ApiLens는 테스트 및 자동화 워크플로우 모두에서 웹소켓 기능을 지원합니다.

### 1. 웹소켓 테스터 (클라이언트)
상단 메뉴의 **Tools -> WebSocket Tester**를 통해 접근합니다.
*   서버 연결 및 메시지 송수신 테스트.
*   Text/JSON 메시지 로그 확인.
*   설정 저장 및 관리.

### 2. 워크플로우 통합
다음 3가지 노드를 사용하여 복잡한 웹소켓 시나리오를 구성할 수 있습니다:

*   **WS Connect**: 연결을 시작합니다.
    *   *Store Session As*: 세션 키(예: `mainWs`)를 지정하여 이후 노드에서 해당 연결을 참조합니다.
    *   *Mode*: "Direct"(동적 URL) 또는 "Config Ref"(저장된 설정 사용) 중 선택.
*   **WS Send**: 활성 세션으로 메시지를 전송합니다.
    *   *Payload*: 템플릿 문법을 지원합니다 (예: `{"token": "{{node.login.response.body.token}}"}`).
*   **WS Wait**: 특정 메시지가 수신될 때까지 대기합니다.
    *   *Match Type*: 텍스트 포함, JSON Path 일치 여부(예: `$.type == "pong"`) 등을 지원.
    *   *Timeout*: 지정된 시간 내 메시지가 없으면 실패 처리.

### 3. 웹(Web) 플랫폼 제약 사항
브라우저 환경(Web)에서 실행 시 주의사항:
*   **커스텀 헤더 불가**: 표준 브라우저 WebSocket API는 핸드쉐이크 시 커스텀 HTTP 헤더(예: `Authorization: Bearer ...`)를 지원하지 않습니다.
*   **우회 방법**: 인증 토큰을 전달하려면 **Query Parameter** (예: `?token=...`)를 사용하거나 **Subprotocol**을 활용해야 합니다.
*   *참고*: 데스크탑 앱(macOS/Windows)에서는 헤더 사용에 제약이 없습니다.
