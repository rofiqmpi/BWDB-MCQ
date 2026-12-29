import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Offline-first day data with silent online refresh.
///
/// 1. Bundled `assets/days.json` ships inside the APK, so the app works
///    fully offline from the first install.
/// 2. When online, the newest `days.json` is fetched from the existing
///    GitHub Pages site (the same place the daily cron publishes to).
///    New days therefore arrive with no reinstall and no app update.
/// 3. The merged result is cached in shared_preferences, so fetched days
///    remain available offline afterwards.
/// Any fetch failure is silent: bundled/cached data is used instead.
class DataService {
  DataService(this._prefs);

  final SharedPreferences _prefs;

  static const String _cacheKey = 'days_cache_v1';
  static const String remoteUrl =
      'https://raw.githubusercontent.com/rofiqmpi/BWDB-MCQ/main/assets/days.json';

  List<DayData> _parse(String raw) {
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((dynamic d) => DayData.fromJson(d as Map<String, dynamic>))
        .toList();
  }

  /// Merge by day number; later sources win for the same day.
  List<DayData> _merge(List<List<DayData>> sources) {
    final Map<int, DayData> byDay = <int, DayData>{};
    for (final List<DayData> source in sources) {
      for (final DayData day in source) {
        byDay[day.day] = day;
      }
    }
    final List<DayData> merged = byDay.values.toList()
      ..sort((DayData a, DayData b) => a.day.compareTo(b.day));
    return merged;
  }

  /// Bundled + cached days, available immediately and offline.
  Future<List<DayData>> loadLocal() async {
    final String bundled = await rootBundle.loadString('assets/days.json');
    final String? cached = _prefs.getString(_cacheKey);
    return _merge(<List<DayData>>[
      _parse(bundled),
      if (cached != null) _parse(cached),
    ]);
  }

  /// Fetch the newest days when online, cache them, and return the merge.
  /// Returns null on any failure (offline, timeout, bad payload).
  Future<List<DayData>?> refresh() async {
    try {
      final http.Response response = await http
          .get(Uri.parse(remoteUrl))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return null;
      }
      final List<DayData> remote =
          _parse(utf8.decode(response.bodyBytes));
      if (remote.isEmpty) {
        return null;
      }
      final List<DayData> local = await loadLocal();
      final List<DayData> merged = _merge(<List<DayData>>[local, remote]);
      await _prefs.setString(
        _cacheKey,
        jsonEncode(merged.map((DayData d) => d.toJson()).toList()),
      );
      return merged;
    } on Exception {
      return null;
    }
  }
}

/// Per-day progress: answers, flags and best score, kept on the device.
class ProgressStore {
  ProgressStore(this._prefs);

  final SharedPreferences _prefs;

  String _key(int day) => 'progress_day_$day';

  Map<String, dynamic> _read(int day) {
    final String? raw = _prefs.getString(_key(day));
    if (raw == null) {
      return <String, dynamic>{};
    }
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  /// Set by FirebaseSync: mirrors every write to the user's cloud ID.
  void Function(int day, Map<String, dynamic> data)? onWrite;

  Future<void> _write(int day, Map<String, dynamic> data) async {
    await _prefs.setString(_key(day), jsonEncode(data));
    onWrite?.call(day, data);
  }

  Map<int, int> answers(int day) {
    final Map<String, dynamic> raw =
        (_read(day)['ans'] as Map<String, dynamic>?) ??
            <String, dynamic>{};
    return raw.map(
      (String k, dynamic v) => MapEntry<int, int>(int.parse(k), v as int),
    );
  }

  Set<int> flags(int day) {
    final List<dynamic> raw =
        (_read(day)['flag'] as List<dynamic>?) ?? <dynamic>[];
    return raw.cast<int>().toSet();
  }

  int? best(int day) => _read(day)['best'] as int?;

  Future<void> saveAnswers(
    int day,
    Map<int, int> answers,
    Set<int> flags,
  ) async {
    final Map<String, dynamic> data = _read(day);
    data['ans'] = answers.map(
      (int k, int v) => MapEntry<String, int>(k.toString(), v),
    );
    data['flag'] = flags.toList();
    await _write(day, data);
  }

  Future<void> saveBest(int day, int score) async {
    final Map<String, dynamic> data = _read(day);
    final int? current = data['best'] as int?;
    if (current == null || score > current) {
      data['best'] = score;
      await _write(day, data);
    }
  }

  Future<void> resetDay(int day) async {
    final Map<String, dynamic> data = _read(day);
    data['ans'] = <String, int>{};
    data['flag'] = <int>[];
    await _write(day, data);
  }
}
