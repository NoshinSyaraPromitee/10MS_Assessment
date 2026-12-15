import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';

class NoticesRepositoryImpl implements NoticesRepository {
  NoticesRepositoryImpl(this._dio, this._prefs);

  final Dio _dio;
  final SharedPreferencesAsync _prefs;
  static const _key = 'read_notice_ids';
  var _ids = <String>{};

  @override
  Future<List<Notice>> fetchNotices() async {
    final res = await _dio.get<Map<String, dynamic>>('/notices');
    final read = await _readIds();
    final notices = [
      for (final json in (res.data!)['notices'] as List)
        Notice.fromJson(json as Map<String, dynamic>),
    ];
    _ids = {for (final n in notices) n.id};
    // Saved read flags win, so read state survives an app restart.
    return [
      for (final n in notices)
        read.contains(n.id) ? n.copyWith(isRead: true) : n,
    ];
  }

  @override
  Future<void> markRead(String id) async {
    await _dio.post<void>('/notices/$id/read');
    await _save({id});
  }

  @override
  Future<void> markUnread(String id) async {
    await _dio.post<void>('/notices/$id/unread');
    final ids = await _readIds()
      ..remove(id);
    await _prefs.setStringList(_key, ids.toList());
  }

  @override
  Future<void> markAllRead() async {
    await _dio.post<void>('/notices/read-all');
    await _save(_ids);
  }

  Future<Set<String>> _readIds() async =>
      (await _prefs.getStringList(_key) ?? const []).toSet();

  Future<void> _save(Set<String> ids) async =>
      _prefs.setStringList(_key, {...await _readIds(), ...ids}.toList());
}
