import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:notice_101/features/notices/presentation/notices_controller.dart';

class _FakeRepo implements NoticesRepository {
  bool failSave = false;
  int saves = 0;

  Notice _n(String id) => Notice(
    id: id,
    category: 'exams',
    titleEn: id,
    titleBn: id,
    bodyEn: id,
    bodyBn: id,
    publishedAt: '09:00:00',
  );

  @override
  Future<List<Notice>> fetchNotices() async => [_n('a'), _n('b')];

  @override
  Future<void> markRead(String id) => _save();

  @override
  Future<void> markUnread(String id) => _save();

  @override
  Future<void> markAllRead() => _save();

  Future<void> _save() async {
    saves++;
    await Future<void>.delayed(Duration.zero);
    if (failSave) throw Exception('save failed');
  }
}

void main() {
  late _FakeRepo repo;
  late ProviderContainer container;

  setUp(() async {
    repo = _FakeRepo();
    container = ProviderContainer.test(
      overrides: [noticesRepositoryProvider.overrideWithValue(repo)],
      retry: (_, _) => null,
    );
    await container.read(noticesControllerProvider.future);
  });

  NoticesController ctrl() =>
      container.read(noticesControllerProvider.notifier);
  bool isRead(String id) => container
      .read(noticesControllerProvider)
      .requireValue
      .firstWhere((n) => n.id == id)
      .isRead;

  test('mark as read is optimistic and ignores a double tap', () async {
    final first = ctrl().markRead('a');
    final second = ctrl().markRead('a');
    expect(isRead('a'), isTrue);
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(repo.saves, 1);
  });

  test('a failed save rolls the notice back to unread', () async {
    repo.failSave = true;
    expect(await ctrl().markRead('a'), isFalse);
    expect(isRead('a'), isFalse);
  });

  test('a failed mark all read rolls every notice back', () async {
    repo.failSave = true;
    expect(await ctrl().markAllRead(), isFalse);
    expect(isRead('a'), isFalse);
    expect(isRead('b'), isFalse);
  });

  test('swipe to unread and undo back to read', () async {
    await ctrl().markRead('a');
    expect(await ctrl().setRead('a', false), isTrue);
    expect(isRead('a'), isFalse);
    expect(await ctrl().setRead('a', true), isTrue);
    expect(isRead('a'), isTrue);
  });

  test('a failed mark unread rolls back to read', () async {
    await ctrl().markRead('a');
    repo.failSave = true;
    expect(await ctrl().setRead('a', false), isFalse);
    expect(isRead('a'), isTrue);
  });
}
