import 'dart:convert';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../workgroup/application/workgroup_controller.dart';
import '../models/request_model.dart';
import '../models/key_value_item.dart';

part 'request_provider.g.dart';

@riverpod
class RequestNotifier extends _$RequestNotifier {
  final _drafts = <String, RequestModel>{};
  final _baseline = <String, String>{};

  List<RequestModel> get tabs =>
      [for (final item in _drafts.values) item.id == state.id ? state : item];
  bool dirty(RequestModel r) => _baseline[r.id] != jsonEncode(r.toJson());

  RequestModel _register(RequestModel model) {
    _drafts[model.id] = model;
    _baseline[model.id] = jsonEncode(model.toJson());
    return model;
  }

  @override
  RequestModel build() {
    // Auto-assign to active workgroup on creation
    // We use read() to avoid rebuilding when selection changes while editing
    final activeGroupId = ref.read(activeWorkgroupIdProvider);
    return _register(
        RequestModel.initial(groupId: activeGroupId ?? 'no-workgroup'));
  }

  void updateMethod(String method) {
    state = state.copyWith(method: method);
  }

  void updateUrl(String url) {
    state = state.copyWith(url: url);
  }

  void updateGroupId(String? groupId) {
    state = state.copyWith(groupId: groupId ?? 'no-workgroup');
  }

  // --- Header CRUD ---
  void addHeader() {
    final newHeaders = List<KeyValueItem>.from(state.headers);
    newHeaders.add(KeyValueItem.initial());
    state = state.copyWith(headers: newHeaders);
  }

  void updateHeader(int index, KeyValueItem item) {
    final newHeaders = List<KeyValueItem>.from(state.headers);
    if (index >= 0 && index < newHeaders.length) {
      newHeaders[index] = item;
      state = state.copyWith(headers: newHeaders);
    }
  }

  void removeHeader(int index) {
    final newHeaders = List<KeyValueItem>.from(state.headers);
    if (index >= 0 && index < newHeaders.length) {
      newHeaders.removeAt(index);
      state = state.copyWith(headers: newHeaders);
    }
  }

  // --- Param CRUD ---
  void addParam() {
    final newParams = List<KeyValueItem>.from(state.params);
    newParams.add(KeyValueItem.initial());
    state = state.copyWith(params: newParams);
  }

  void updateParam(int index, KeyValueItem item) {
    final newParams = List<KeyValueItem>.from(state.params);
    if (index >= 0 && index < newParams.length) {
      newParams[index] = item;
      state = state.copyWith(params: newParams);
    }
  }

  void removeParam(int index) {
    final newParams = List<KeyValueItem>.from(state.params);
    if (index >= 0 && index < newParams.length) {
      newParams.removeAt(index);
      state = state.copyWith(params: newParams);
    }
  }

  // --- Body ---
  void updateBody(String body) {
    state = state.copyWith(body: body);
  }

  void updateBodyType(RequestBodyType type) {
    state = state.copyWith(bodyType: type);
  }

  // --- Auth ---
  void updateAuthType(AuthType type) {
    state = state.copyWith(authType: type);
  }

  void updateAuthData(Map<String, String> data) {
    state = state.copyWith(authData: data);
  }

  void open(RequestModel next, {bool unsaved = false}) {
    if (next.id == state.id) return;
    _drafts[state.id] = state;
    state = _drafts[next.id] ?? _register(next);
    if (unsaved) _baseline.remove(next.id);
  }

  void restoreRequest(RequestModel model) {
    if (state.id == model.id) {
      state = model;
    } else {
      open(model);
    }
  }

  void saved(RequestModel original, RequestModel saved) {
    if (saved.id != original.id) {
      open(saved);
      return;
    }
    if (!_drafts.containsKey(saved.id)) return;
    _baseline[saved.id] = jsonEncode(saved.toJson());
    final latest = state.id == saved.id ? state : _drafts[saved.id]!;
    final updated = latest.copyWith(name: saved.name, groupId: saved.groupId);
    _drafts[saved.id] = updated;
    if (state.id == saved.id) state = updated;
  }

  void close(String id) {
    final index = _drafts.keys.toList().indexOf(id);
    if (index < 0) return;
    _drafts.remove(id);
    _baseline.remove(id);
    if (state.id != id) {
      state = state.copyWith();
    } else if (_drafts.isEmpty) {
      state = _register(RequestModel.initial(
          groupId: ref.read(activeWorkgroupIdProvider) ?? 'no-workgroup'));
    } else {
      state = _drafts.values.elementAt(index.clamp(0, _drafts.length - 1));
    }
  }

  void resetForNewRequest() {
    open(RequestModel.initial(
        groupId: ref.read(activeWorkgroupIdProvider) ?? 'no-workgroup'));
  }
}
