// Keep request payloads and authentication data out of the dashboard.
typedef HistoryEntry = ({
  int id,
  String method,
  String endpoint,
  DateTime time,
  int status,
  int ms
});

class HistoryWindow {
  final List<DateTime> times;
  final List<int> statuses;
  final List<int> durations;
  final List<HistoryEntry> recent;

  const HistoryWindow(this.times, this.statuses, this.durations, this.recent);

  static String endpoint(String url) {
    final bare = url.split(RegExp(r'[?#]')).first;
    return bare.replaceFirstMapped(
        RegExp(r'^([^/]*//)?[^/]*@'), (m) => m[1] ?? '');
  }
}
