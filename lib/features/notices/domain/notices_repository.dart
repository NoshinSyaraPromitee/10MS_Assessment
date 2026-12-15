import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'notice.dart';

part 'notices_repository.g.dart';

abstract interface class NoticesRepository {
  Future<List<Notice>> fetchNotices();
  Future<void> markRead(String id);
  Future<void> markUnread(String id);
  Future<void> markAllRead();
}

/// Overridden in main.dart, so presentation never imports the data layer.
@Riverpod(keepAlive: true)
NoticesRepository noticesRepository(Ref ref) =>
    throw UnimplementedError('Override noticesRepositoryProvider in main.dart');
