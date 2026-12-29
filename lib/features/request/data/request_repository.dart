import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/request_model.dart';

class RequestRepository {
  static const String _boxName = 'saved_requests';
  late Box _box;

  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  List<RequestModel> getAll() {
    return _box.values.map((e) {
      // Handle potential dynamic/map issues from Hive
      final Map<String, dynamic> map = jsonDecode(jsonEncode(e));
      return _fromJson(map);
    }).toList();
  }

  Future<void> save(RequestModel request) async {
    await _box.put(request.id, _toJson(request));
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Map<String, dynamic> _toJson(RequestModel model) => model.toJson();
  RequestModel _fromJson(Map<String, dynamic> json) =>
      RequestModel.fromJson(json);
}

final requestRepositoryProvider = Provider<RequestRepository>((ref) {
  return RequestRepository();
});
