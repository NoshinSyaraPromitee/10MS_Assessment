import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';

part 'notices_controller.g.dart';

@Riverpod(keepAlive: true)
class NoticesController extends _$NoticesController {
  /// Ids with a save in flight: blocks double taps, and stops a refresh
  /// landing mid-save from undoing the optimistic "read".
  final _saving = <String>{};

  NoticesRepository get _repo => ref.read(noticesRepositoryProvider);

  @override
  Future<List<Notice>> build() => _fetch();

  Future<List<Notice>> _fetch() async => [
    for (final n in await _repo.fetchNotices())
      _saving.contains(n.id) ? n.copyWith(isRead: true) : n,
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
  Future<bool> markRead(String id) =>
      _optimistic({id}, () => _repo.markRead(id));

  Future<bool> markAllRead() => _optimistic({
    for (final n in state.value ?? const <Notice>[])
      if (!n.isRead) n.id,
  }, _repo.markAllRead);

  Future<bool> _optimistic(
    Set<String> ids,
    Future<void> Function() save,
  ) async {
    final unread = {
      for (final n in state.value ?? const <Notice>[])
        if (!n.isRead && ids.contains(n.id) && !_saving.contains(n.id)) n.id,
    };
    if (unread.isEmpty) return true;

    _saving.addAll(unread);
    _setRead(unread, true);
    try {
      await save();
      return true;
    } catch (_) {
      _setRead(unread, false);
      return false;
    } finally {
      _saving.removeAll(unread);
    }
  }

  void _setRead(Set<String> ids, bool read) {
    final list = state.value;
    if (list == null) return;
    state = AsyncData([
      for (final n in list) ids.contains(n.id) ? n.copyWith(isRead: read) : n,
    ]);
  }
}
