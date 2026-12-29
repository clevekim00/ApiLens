import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/navigation_provider.dart';
import '../../request/models/key_value_item.dart';
import '../../request/models/request_model.dart';
import '../../request/providers/request_provider.dart';
import '../models/history_item.dart';

void restoreHistory(WidgetRef ref, HistoryItem item) {
  List<KeyValueItem> fields(String json) => [
        for (final e in jsonDecode(json) as List)
          KeyValueItem(
              id: const Uuid().v4(),
              key: e['key'],
              value: e['value'],
              isEnabled: e['isEnabled'] ?? true)
      ];
  final auth = jsonDecode(item.authJson) as Map;
  final snapshot = auth['requestSnapshot'];
  final id = const Uuid().v4();
  final request = snapshot is Map
      ? RequestModel.fromJson(Map<String, dynamic>.from(snapshot))
          .copyWith(id: id)
      : RequestModel(
          id: id,
          method: item.method,
          url: item.url,
          headers: fields(item.headersJson),
          params: fields(item.paramsJson),
          body: item.body,
          authType: AuthType.values.firstWhere((e) => e.name == auth['type'],
              orElse: () => AuthType.none),
          authData: Map<String, String>.from(auth['data'] ?? {}));
  ref.read(requestNotifierProvider.notifier).open(request, unsaved: true);
  ref.read(clientProtocolProvider.notifier).state = ClientProtocol.http;
  ref.read(navigationProvider.notifier).setIndex(1);
}
