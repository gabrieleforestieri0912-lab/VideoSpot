import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/video.dart';

/// A tiny offline-safe queue of YouTube URLs the user tried to import
/// while the service was unreachable. When the app comes back online, the
/// library provider drains the queue.
class ImportQueueService {
  static const _key = 'youtify.import_queue.v1';

  Future<List<PendingImport>> all() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List;
    return decoded
        .cast<Map<String, dynamic>>()
        .map(PendingImport.fromJson)
        .toList();
  }

  Future<void> add(PendingImport item) async {
    final list = await all();
    list.add(item);
    await _persist(list);
  }

  Future<void> remove(int index) async {
    final list = await all();
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    await _persist(list);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  Future<void> _persist(List<PendingImport> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}
