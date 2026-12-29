import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'extract_field': 'Use a response field in a workflow',
      'extract_name': 'Variable name',
      'extract_next': 'Use as Bearer token in',
      'extract_only': 'Extract variable only',
      'extract_explain':
          'Each run reads {ref} from the response. The workflow uses copies of the requests.',
      'extract_unsupported':
          'Choose an HTTP request with a URL. Basic auth and Protobuf conversion are unsupported.',
      'dash_title': 'HTTP activity',
      'dash_source': 'Local history · all workgroups',
      'dash_hour': '1h',
      'dash_day': '24h',
      'dash_week': '7d',
      'dash_refresh': 'Refresh history',
      'dash_error': 'Could not load local history.',
      'dash_retry': 'Retry',
      'dash_empty': 'No HTTP requests in this period.',
      'dash_open': 'Open requests',
      'dash_recent': 'Recent requests',
      'dash_restore': 'Select a row to open a copy in a new tab',
      'dash_restore_error':
          'This request is unavailable. Refresh and try again.',
      'requests_total': 'Total requests',
      'dash_success': 'Success rate',
      'dash_avg': 'Avg. latency',
      'dash_errors': 'Errors',
      'dash_error_rate': 'Error rate',
      'dash_traffic': 'Request volume',
      'dash_responses': '1xx–3xx',
      'request_name': 'Request name',
      'discard_prompt': 'Discard changes and close?',
      'discard': 'Discard',
      'send': 'Send',
      'sending': 'Sending',
      'stale': 'Previous version',
      'no_results': 'No matching requests',
      'add_workflow': 'Add to workflow',
      'find_request': 'Find request',
      'find_response': 'Find in response',
      'demo': 'Sample data',
      'dashboard': 'Dashboard',
      'requests': 'Requests',
      'workflows': 'Workflows',
      'import': 'Import',
      'load_hub': 'Load Hub',
      'explorer': 'Explorer',
      'history': 'HISTORY',
      'filter_requests': 'Filter requests...',
      'settings': 'Settings',
      'language': 'Language',
      'theme': 'Theme',
      'help': 'Documentation',
      'getting_started': 'Getting Started',
      'rest_builder': 'REST Request Builder',
      'workflow_editor': 'Workflow Editor',
      'shortcuts': 'Keyboard Shortcuts',
      'params': 'Params',
      'auth': 'Auth',
      'headers': 'Headers',
      'body': 'Body',
      'scripts': 'Scripts',
      'response': 'Response',
      'import_curl': 'Import cURL',
      'export_curl': 'Export cURL',
      'cancel': 'Cancel',
      'copy': 'Copy',
      'close': 'Close',
      'samples': 'Samples',
      'new': 'New',
      'open': 'Open',
      'save': 'Save',
      'run': 'Run',
      'save_as': 'Save as',
      'unsaved': 'Unsaved',
      'saved': 'Saved',
    },
    'ko': {
      'extract_field': '응답 필드를 워크플로우 변수로 사용',
      'extract_name': '변수 이름',
      'extract_next': '다음 요청의 Bearer 인증에 연결',
      'extract_only': '변수만 추출',
      'extract_explain': '실행할 때마다 {ref} 값을 추출합니다. 요청은 복사되며 원본은 유지됩니다.',
      'extract_unsupported':
          'URL이 있는 일반 HTTP 요청을 선택하세요. Basic 인증과 Protobuf 변환은 지원하지 않습니다.',
      'dash_title': 'HTTP 실행 현황',
      'dash_source': '로컬 이력 · 전체 워크그룹',
      'dash_hour': '1시간',
      'dash_day': '24시간',
      'dash_week': '7일',
      'dash_refresh': '이력 새로고침',
      'dash_error': '로컬 실행 이력을 불러오지 못했습니다.',
      'dash_retry': '다시 시도',
      'dash_empty': '이 기간에 실행한 HTTP 요청이 없습니다.',
      'dash_open': '요청 화면으로 이동',
      'dash_recent': '최근 실행 요청',
      'dash_restore': '행을 선택하면 새 탭에 복사됩니다',
      'dash_restore_error': '이 요청을 열 수 없습니다. 새로고침 후 다시 시도하세요.',
      'requests_total': '전체 요청',
      'dash_success': '성공률',
      'dash_avg': '평균 응답 시간',
      'dash_errors': '오류',
      'dash_error_rate': '오류율',
      'dash_traffic': '시간대별 요청 수',
      'dash_responses': '1xx~3xx 응답',
      'request_name': '요청 이름',
      'discard_prompt': '변경 사항을 버리고 닫을까요?',
      'discard': '버리기',
      'send': '전송',
      'sending': '전송 중',
      'stale': '수정 전 응답',
      'no_results': '일치하는 요청이 없습니다',
      'add_workflow': '워크플로우에 추가',
      'find_request': '요청 검색',
      'find_response': '응답 검색',
      'demo': '샘플 데이터',
      'dashboard': '대시보드',
      'requests': '요청',
      'workflows': '워크플로우',
      'import': '가져오기',
      'load_hub': '로드 허브',
      'explorer': '탐색기',
      'history': '히스토리',
      'filter_requests': '요청 필터링...',
      'settings': '설정',
      'language': '언어',
      'theme': '테마',
      'help': '도움말',
      'getting_started': '시작하기',
      'rest_builder': 'REST 요청 빌더',
      'workflow_editor': '워크플로우 에디터',
      'shortcuts': '단축키',
      'params': '파라미터',
      'auth': '인증',
      'headers': '헤더',
      'body': '바디',
      'scripts': '스크립트',
      'response': '응답',
      'import_curl': 'cURL 가져오기',
      'export_curl': 'cURL 내보내기',
      'cancel': '취소',
      'copy': '복사',
      'close': '닫기',
      'samples': '샘플',
      'new': '신규',
      'open': '열기',
      'save': '저장',
      'run': '실행',
      'save_as': '다른 이름으로 저장',
      'unsaved': '저장되지 않음',
      'saved': '저장됨',
    },
    'zh': {
      'extract_field': '在工作流中使用响应字段',
      'extract_name': '变量名',
      'extract_next': '用于下一请求的 Bearer 认证',
      'extract_only': '仅提取变量',
      'extract_explain': '每次运行都会提取 {ref}。工作流使用请求副本，原请求保持不变。',
      'extract_unsupported': '请选用带有 URL 的 HTTP 请求。暂不支持 Basic 认证和 Protobuf 转换。',
      'dash_title': 'HTTP 请求概览',
      'dash_source': '本地历史 · 所有工作组',
      'dash_hour': '1小时',
      'dash_day': '24小时',
      'dash_week': '7天',
      'dash_refresh': '刷新历史',
      'dash_error': '无法加载本地历史记录。',
      'dash_retry': '重试',
      'dash_empty': '此时间段内没有 HTTP 请求。',
      'dash_open': '打开请求',
      'dash_recent': '最近请求',
      'dash_restore': '选择一行，在新标签页中打开副本',
      'dash_restore_error': '无法打开此请求，请刷新后重试。',
      'requests_total': '请求总数',
      'dash_success': '成功率',
      'dash_avg': '平均响应时间',
      'dash_errors': '错误',
      'dash_error_rate': '错误率',
      'dash_traffic': '请求量趋势',
      'dash_responses': '1xx–3xx 响应',
      'request_name': '请求名称',
      'discard_prompt': '放弃修改并关闭？',
      'discard': '放弃',
      'send': '发送',
      'sending': '发送中',
      'stale': '修改前的响应',
      'no_results': '没有匹配的请求',
      'add_workflow': '添加到工作流',
      'find_request': '查找请求',
      'find_response': '查找响应',
      'demo': '示例数据',
      'dashboard': '仪表板',
      'requests': '请求',
      'workflows': '工作流',
      'import': '导入',
      'load_hub': 'Load Hub',
      'explorer': '资源管理器',
      'history': '历史记录',
      'filter_requests': '筛选请求...',
      'settings': '设置',
      'language': '语言',
      'theme': '主题',
      'help': '文档',
      'getting_started': '入门指南',
      'rest_builder': 'REST 请求构建器',
      'workflow_editor': '工作流编辑器',
      'shortcuts': '键盘快捷键',
      'params': '参数',
      'auth': '认证',
      'headers': '请求头',
      'body': '主体',
      'scripts': '脚本',
      'response': '响应',
      'import_curl': '导入 cURL',
      'export_curl': '导出 cURL',
      'cancel': '取消',
      'copy': '复制',
      'close': '关闭',
      'samples': '样本',
      'new': '新建',
      'open': '打开',
      'save': '保存',
      'run': '运行',
      'save_as': '另存为',
      'unsaved': '未保存',
      'saved': '已保存',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }

  // --- Help Content (returning Map for complex structures) ---

  Map<String, dynamic> get helpContent {
    switch (locale.languageCode) {
      case 'ko':
        return _koHelp;
      case 'zh':
        return _zhHelp;
      case 'en':
      default:
        return _enHelp;
    }
  }

  static final Map<String, dynamic> _enHelp = {
    'getting_started': {
      'title': 'Getting Started with ApiLens',
      'p1':
          'ApiLens is a highly optimized, workflow-centric API workspace designed for backend developers and QA engineers.',
      'h2': 'The Workspace Layout',
      'p2': 'The main workspace is divided into three primary regions:',
      'b1':
          'Top Navigation: Switch between HTTP Requests, Workflows, and Swagger Imports.',
      'b2':
          'Explorer (Left): Organize your requests into nested workgroups and folders.',
      'b3':
          'Main Editor (Right): Craft requests, view responses, or design complex logic visually.',
    },
    'workflow_editor': {
      'title': 'Workflow Editor',
      'p1':
          'The Workflow Editor allows you to chain multiple API requests together, parse responses, and create complex testing scenarios.',
      'h2_1': '1. Types of Nodes',
      'n1': 'Entry Point: Execution begins here.',
      'n2': 'HTTP Request: Executes an API call.',
      'n3': 'Logic: Evaluates a JSONPath condition.',
      'n4': 'Loop: Iterates over an array.',
      'h2_2': '2. Connecting Nodes',
      'p2': 'Drag from the output port to the input port of another node.',
      'h2_3': '3. Data Binding',
      'p3': r'Use syntax like $.responses.<node_id>.data.<path>.',
    },
  };

  static final Map<String, dynamic> _koHelp = {
    'getting_started': {
      'title': 'ApiLens 시작하기',
      'p1':
          'ApiLens는 백엔드 개발자와 QA 엔지니어를 위해 설계된 고도로 최적화된 워크플로우 중심의 API 워크스페이스입니다.',
      'h2': '워크스페이스 레이아웃',
      'p2': '메인 워크스페이스는 세 가지 주요 영역으로 나뉩니다:',
      'b1': '상단 네비게이션: HTTP 요청, 워크플로우, Swagger 가져오기 간의 전환.',
      'b2': '탐색기 (좌측): 요청을 중첩된 워크그룹 및 폴더로 구성.',
      'b3': '메인 에디터 (우측): 요청 제작, 응답 확인 또는 복잡한 로직 시각적 설계.',
    },
    'workflow_editor': {
      'title': '워크플로우 에디터',
      'p1':
          '워크플로우 에디터는 여러 API 요청을 체인으로 연결하고, 응답을 파싱하며, 복잡한 테스트 시나리오를 생성할 수 있게 해줍니다.',
      'h2_1': '1. 노드 유형',
      'n1': '진입점 (Start): 여기서부터 실행이 시작됩니다.',
      'n2': 'HTTP 요청 노드: API 호출을 실행합니다.',
      'n3': '로직 (조건) 노드: JSONPath 조건을 평가합니다.',
      'n4': '루프 노드: 배열을 순회합니다.',
      'h2_2': '2. 노드 연결',
      'p2': '출력 포트에서 다른 노드의 입력 포트로 드래그하여 연결합니다.',
      'h2_3': '3. 데이터 바인딩',
      'p3': r'$.responses.<node_id>.data.<path> 와 같은 문법을 사용하세요.',
    },
  };

  static final Map<String, dynamic> _zhHelp = {
    'getting_started': {
      'title': 'ApiLens 入门指南',
      'p1': 'ApiLens 是一个高度优化的、以工作流为中心的 API 工作区，专为后端开发人员和 QA 工程师设计。',
      'h2': '工作区布局',
      'p2': '主工作区分为三个主要区域：',
      'b1': '顶部导航：在 HTTP 请求、工作流和 Swagger 导入之间切换。',
      'b2': '资源管理器（左侧）：将请求组织到嵌套的工作组和文件夹中。',
      'b3': '主编辑器（右侧）：制作请求、查看响应或以可视化方式设计复杂的逻辑。',
    },
    'workflow_editor': {
      'title': '工作流编辑器',
      'p1': '工作流编辑器允许您将多个 API 请求链接在一起，解析响应并创建复杂的测试场景。',
      'h2_1': '1. 节点类型',
      'n1': '入口点：执行从此开始。',
      'n2': 'HTTP 请求节点：执行 API 调用。',
      'n3': '逻辑（条件）节点：评估 JSONPath 条件。',
      'n4': '循环节点：遍历数组。',
      'h2_2': '2. 连接节点',
      'p2': '从输出端口拖动到另一个节点的输入端口。',
      'h2_3': '3. 数据绑定',
      'p3': r'使用类似 $.responses.<node_id>.data.<path> 的语法。',
    },
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ko', 'zh'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
