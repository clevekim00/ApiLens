# ApiLens · 기능별 실습 가이드

[한국어](ko.md) · [English](en.md) · [简体中文](zh.md)

처음이라면 1장과 2장을 차례로 따라 해 보세요. 요청 한 건을 보내고 대시보드에서 같은 기록을 찾을 수 있습니다.

각 영상은 실습용 데이터로 촬영했으며 자동으로 반복 재생됩니다. 일시 정지하거나 원하는 구간을 다시 보려면 영상 아래의 MP4를 여세요.

## 1. HTTP 요청 보내기와 탭 관리

![HTTP 요청 보내기와 탭 관리](previews/requests-ko.webp)

[MP4 열기 · 0:25](videos/requests-ko.mp4)

1. **요청 → HTTP**에서 GET을 선택하고 `https://jsonplaceholder.typicode.com/todos/1`을 입력합니다. 인증이나 본문 없이 **전송**합니다.
2. 응답에서 `200`, 소요 시간, JSON의 `id` 값 `1`을 확인합니다. **저장**에서 워크그룹을 선택하고 `Todo 1`로 저장합니다. 영상의 `Session`은 3장에서 사용하는 별도 예제입니다.
3. **+**로 새 탭을 열고 경로 끝을 `/todos/2`로 바꿔 전송합니다. 첫 탭으로 돌아가면 이전 응답이 남아 있습니다. 요청이나 환경을 바꾼 뒤 **수정 전 응답**이 보이면 다시 전송하세요.
4. 탐색기에서 저장한 이름을 열거나 단축키로 검색합니다. ●가 있는 탭은 종료 전에 저장하세요. **다른 이름으로 저장**을 쓰면 원본을 유지합니다.

**환경 전환** · 위쪽 환경 선택기 옆 톱니바퀴에서 환경을 만들고 `api`에 `https://jsonplaceholder.typicode.com`을 넣어 저장합니다. 그 환경을 선택하고 HTTP 주소를 `{{api}}/todos/1`로 바꿔 같은 결과가 나오는지 확인합니다. 워크플로우에서는 `{{env.api}}`로 참조합니다.

**단축키** · macOS는 ⌘, Windows와 Linux는 Ctrl을 함께 누릅니다. N과 W로 탭을 열고 닫습니다. L로 URL에 이동하고 Enter로 전송합니다. S는 저장, Shift+S는 다른 이름으로 저장, K는 명령과 저장 요청 검색, F는 응답 검색입니다.

## 2. 대시보드에서 실행 이력 확인하기

![대시보드에서 실행 이력 확인하기](previews/dashboard-ko.webp)

[MP4 열기 · 0:27](videos/dashboard-ko.mp4)

1. **대시보드**에서 **24시간**을 확인합니다. **1시간**은 5분씩, **24시간**은 1시간씩, **7일**은 24시간씩 나눕니다. 모두 현재 시각을 기준으로 계산합니다.
2. 그래프의 빨간 구간과 최근 실행 목록의 상태 코드를 비교합니다. 성공률은 전체 기록 중 2xx 비율입니다. 4xx·5xx와 응답 없음은 오류입니다. 1xx·3xx는 전체에만 포함됩니다. 평균과 P95는 HTTP 응답을 받은 기록만 사용합니다. P95는 응답 시간을 오름차순으로 정렬했을 때 95% 지점의 값입니다.
3. 최근 10건 중 한 행을 누르면 미저장 복사본이 새 탭에 열립니다. 목록은 URL의 사용자 정보, 쿼리, 프래그먼트를 숨깁니다. 복사본에는 원래 인증 설정과 본문이 있을 수 있으므로 전송 전에 환경과 내용을 확인하세요. 자동 전송되지 않습니다.

**집계 범위** · 이 기기의 모든 워크그룹에서 요청 탭으로 실행해 기록된 HTTP 요청을 집계합니다. HTTP Protobuf도 포함합니다. 사이드바의 검색 조건과 50건 표시 제한은 적용되지 않습니다. 취소한 요청, 워크플로우 실행, WebSocket, GraphQL, Load Hub는 제외합니다.

**기록이 안 보일 때** · 기간을 늘리거나 새로고침을 누르세요. 기록이 없으면 **요청 화면으로 이동**에서 먼저 전송합니다. 화면을 열어 두면 이력 변경 시와 매분 갱신됩니다. 삭제한 이력은 집계에서도 빠집니다.

## 3. 응답에서 토큰을 꺼내 다음 요청에 연결하기

![응답에서 토큰을 꺼내 다음 요청에 연결하기](previews/workflow-ko.webp)

[MP4 열기 · 0:27](videos/workflow-ko.mp4)

1. 테스트 서버에서 `{"accessToken":"demo"}`처럼 응답하는 로그인 요청을 `Session`으로, 토큰을 받을 요청을 `Orders`로 저장합니다. 1장의 공개 API에는 토큰이 없습니다. 필드 추출만 연습하려면 `userId`를 선택하고 다음 요청은 지정하지 마세요.
2. 로그인 요청을 전송하고 응답 JSON 트리의 `accessToken` 옆 연결 아이콘을 누릅니다. 변수 이름으로 `accessToken`을 입력하고 다음 요청으로 `Orders`를 선택해 추가합니다.
3. **워크플로우**에서 Session → Orders 연결, **Variables**의 `$.accessToken` 경로와 Orders의 `Authorization: Bearer {{vars.accessToken}}` 헤더를 확인합니다. 영상은 연결 확인까지 보여 줍니다.
4. 실행 전에 시작 노드에서 두 요청까지 연결된 경로를 확인합니다. **실행**을 누른 뒤 로그에서 각 노드의 상태와 출력을 확인합니다. 매번 새 성공 응답에서 값을 읽습니다. 경로가 없거나 객체·배열이면 문자열이나 숫자 같은 하위 값을 선택하세요.

탐색기에서 저장한 요청을 캔버스로 끌거나 **⋯ → 워크플로우에 추가**를 선택할 수도 있습니다. 노드는 독립된 복사본입니다. Basic 인증이나 Protobuf 변환을 사용하는 요청은 복사할 수 없습니다. 공유 전에 헤더와 본문에 비밀값이 남아 있는지 확인하세요.

## 4. OpenAPI 가져오기와 Load Hub 지표 보기

![OpenAPI 가져오기와 Load Hub 지표 보기](previews/import-ko.webp)

[MP4 열기 · 0:21](videos/import-ko.mp4)

1. [example.json](example.json)을 저장한 뒤 **가져오기 → Choose Spec File**에서 엽니다. 자신의 명세 URL이나 JSON·YAML 파일도 사용할 수 있습니다.
2. `QA Petstore`에서 `Users` 태그를 찾고 `GET /users`만 선택합니다. **Select visible**을 쓰면 보이는 작업 전체가 선택되므로 저장 전 개수를 확인하세요. **Import**를 누르고 탐색기에서 가져온 요청의 `page` 파라미터를 확인합니다. 예제 서버 주소는 실습용이므로 실제 전송 전에 테스트 주소로 변경하세요.
3. **로드 허브 → Metrics**에서 초당 요청 수와 P95를 확인합니다. 초기 화면은 샘플입니다. 실제 부하 테스트는 허가된 환경에서 에이전트와 워크플로우를 준비한 뒤 진행하세요. **Machines**에서 연결 상태를, **Runs**에서 실행 상태를, **Reports**에서 결과를 확인합니다.

영상은 가져오기 전 작업 선택과 샘플 지표 조회까지 보여 줍니다. 원격 부하를 발생시키지 않습니다.

## 5. WebSocket · GraphQL · HTTP Protobuf 사용하기

![WebSocket · GraphQL · HTTP Protobuf 사용하기](previews/protocols-ko.webp)

[MP4 열기 · 0:36](videos/protocols-ko.mp4)

요청 화면 왼쪽 위의 **HTTP** 메뉴에서 클라이언트를 바꿉니다. 영상은 각 편집기의 위치를 보여 줍니다. 전송 실습에는 해당 프로토콜을 지원하는 테스트 서버가 필요합니다.

- **WebSocket** · `wss://` 주소를 입력하고 **Connect**를 누릅니다. 에코 서버라면 `{"type":"ping"}`을 보내 수신 로그에서 같은 내용을 확인하고 연결을 종료합니다.
- **GraphQL** · 엔드포인트를 지정하고 **Query**에 `query { __typename }`, **Variables**에 `{}`를 넣습니다. **Execute**를 누르고 `data.__typename` 또는 `errors`를 확인합니다. 서버가 허용하면 **Schema**에서 지원 타입을 탐색합니다.
- **HTTP Protobuf** · 데스크톱에서 JDK와 `mj_proto_assist`의 CLI 배포본을 준비합니다. **Settings → Protobuf Engine**에 `cli/build/install/proto-assist/bin/proto-assist`를 지정하고 연결을 테스트합니다. **HTTP / REST → Protobuf**에서 의존성을 포함한 FileDescriptorSet을 엽니다. 원본 `.proto`는 직접 읽지 않습니다. POST와 PROTOBUF 본문, 메시지 타입을 선택하고 ProtoJSON을 입력한 뒤 인코딩을 확인합니다. GET·HEAD에는 Protobuf 본문을 쓸 수 없습니다. 바이너리 응답은 **Protobuf 응답 해석**을 켜고 성공 타입을 선택한 뒤 전송합니다. 편집기를 여는 것만으로는 해석이 켜지지 않습니다.
