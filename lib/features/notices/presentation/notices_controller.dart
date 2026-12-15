import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';

part 'notices_controller.g.dart';

@Riverpod(keepAlive: true)
class NoticesController extends _$NoticesController {
  /// Saves in flight (id -> read flag being saved). Blocks double taps, and
  /// stops a refresh landing mid-save from undoing the optimistic change.
  final _saving = <String, bool>{};

  NoticesRepository get _repo => ref.read(noticesRepositoryProvider);

  @override
  Future<List<Notice>> build() => _fetch();

  Future<List<Notice>> _fetch() async => [
    for (final n in await _repo.fetchNotices())
      n.copyWith(isRead: _saving[n.id] ?? n.isRead),
  ];

  /// Pull to refresh. Keeps the current list if it fails.
  Future<bool> refresh() async {
    try {
      state = AsyncData(await _fetch());
      return true;
    } catch (e, st) {
      if (!state.hasValue) state = AsyncError(e, st);
      return false;
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading();
    await refresh();
  }

  /// Optimistic. Returns false when the save failed and the notice rolled back.
  Future<bool> markRead(String id) => setRead(id, true);

  /// Used by swipe and its undo.
  Future<bool> setRead(String id, bool read) => _optimistic(
    {id},
    read,
    () => read ? _repo.markRead(id) : _repo.markUnread(id),
  );

  Future<bool> markAllRead() => _optimistic(
    {
      for (final n in state.value ?? const <Notice>[])
        if (!n.isRead) n.id,
    },
    true,
    _repo.markAllRead,
  );

  Future<bool> _optimistic(
    Set<String> ids,
    bool read,
    Future<void> Function() save,
  ) async {
    final changing = {
      for (final n in state.value ?? const <Notice>[])
        if (n.isRead != read &&
            ids.contains(n.id) &&
            !_saving.containsKey(n.id))
          n.id,
    };
    if (changing.isEmpty) return true;

    for (final id in changing) {
      _saving[id] = read;
    }
    _set(changing, read);
    try {
      await save();
      return true;
    } catch (_) {
      _set(changing, !read);
      return false;
    } finally {
      changing.forEach(_saving.remove);
    }
  }

  void _set(Set<String> ids, bool read) {
    final list = state.value;
    if (list == null) return;
    state = AsyncData([
      for (final n in list) ids.contains(n.id) ? n.copyWith(isRead: read) : n,
    ]);
  }
}
