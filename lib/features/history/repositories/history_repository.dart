import '../models/history_window.dart';
import 'package:isar/isar.dart';
import '../models/history_item.dart';

class HistoryRepository {
  final Isar _isar;

  HistoryRepository(this._isar);

  Future<void> addHistory(HistoryItem item) async {
    await _isar.writeTxn(() async {
      await _isar.historyItems.put(item);
    });
  }

  Future<List<HistoryItem>> getHistory({String? query, int limit = 50}) async {
    if (query != null && query.isNotEmpty) {
      return await _isar.historyItems
          .filter()
          .urlContains(query, caseSensitive: false)
          .or()
          .methodContains(query, caseSensitive: false)
          .sortByCreatedAtDesc()
          .limit(limit)
          .findAll();
    } else {
      return await _isar.historyItems
          .where()
          .sortByCreatedAtDesc()
          .limit(limit)
          .findAll();
    }
  }

  Stream<void> watchHistory() =>
      _isar.historyItems.watchLazy(fireImmediately: true);

  Future<HistoryItem?> byId(int id) => _isar.historyItems.get(id);

  // Read columns from a single snapshot. Only the ten visible rows need URLs.
  Future<HistoryWindow> readWindow(DateTime start, DateTime end) =>
      _isar.txn(() async {
        final range = _isar.historyItems
            .where(sort: Sort.desc)
            .createdAtBetween(start, end);
        final times = await range.createdAtProperty().findAll();
        final codes = await range.statusCodeProperty().findAll();
        final durations = await range.durationMsProperty().findAll();
        final page = range.limit(10);
        final ids = await page.idProperty().findAll();
        final methods = await page.methodProperty().findAll();
        final urls = await page.urlProperty().findAll();
        return HistoryWindow(times, codes, durations, [
          for (int i = 0; i < ids.length; i++)
            (
              id: ids[i],
              method: methods[i],
              endpoint: HistoryWindow.endpoint(urls[i]),
              time: times[i],
              status: codes[i],
              ms: durations[i]
            )
        ]);
      });

  Future<void> clearHistory() async {
    await _isar.writeTxn(() async {
      await _isar.historyItems.clear();
    });
  }

  Future<void> deleteHistory(Id id) async {
    await _isar.writeTxn(() async {
      await _isar.historyItems.delete(id);
    });
  }
}
