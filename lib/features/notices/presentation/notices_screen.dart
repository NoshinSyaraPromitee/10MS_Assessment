import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/debug.dart';
import '../../../core/theme.dart';
import '../domain/notice.dart';
import 'notices_controller.dart';
import 'widgets.dart';

/// The pills the wireframe shows, in order.
const _filters = ['all', 'unread', 'exams', 'classes'];

class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  String _filter = 'all';
  final _expanded = <String>{};

  NoticesController get _ctrl => ref.read(noticesControllerProvider.notifier);

  Future<void> _open(Notice n) async {
    final opening = _expanded.add(n.id);
    if (!opening) _expanded.remove(n.id);
    setState(() {});
    if (opening && !n.isRead) await _setRead(n.id, true);
  }

  /// Saves the read flag. On failure the notice rolls back and Retry is offered.
  Future<void> _setRead(String id, bool read) async {
    if (await _ctrl.setRead(id, read) || !mounted) return;
    if (read) setState(() => _expanded.remove(id)); // closed and unread again
    _snack(
      read ? 'save_failed' : 'save_unread_failed',
      onAction: () => _setRead(id, read),
    );
  }

  /// Swipe either way flips read/unread, with Undo in the snackbar.
  void _swipe(Notice n) {
    final read = !n.isRead;
    _snack(
      read ? 'marked_read' : 'marked_unread',
      action: 'undo',
      onAction: () => _setRead(n.id, !read),
    );
    _setRead(n.id, read);
  }

  Future<void> _markAllRead() async {
    if (!await _ctrl.markAllRead() && mounted) {
      _snack('save_all_failed', onAction: _markAllRead);
    }
  }

  Future<void> _refresh() async {
    if (!await _ctrl.refresh() &&
        mounted &&
        ref.read(noticesControllerProvider).hasValue) {
      _snack('refresh_failed');
    }
  }

  void _snack(
    String key, {
    String action = 'retry_action',
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.tr(key)),
          action: onAction == null
              ? null
              : SnackBarAction(label: context.tr(action), onPressed: onAction),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(noticesControllerProvider);
    final notices = async.value ?? const <Notice>[];

    return Scaffold(
      appBar: AppBar(
        // Long-press the title for language and debug switches, so the bar
        // stays like the wireframe.
        title: GestureDetector(
          onLongPress: _settings,
          child: Text(context.tr('app_title')),
        ),
        actions: [
          if (notices.isNotEmpty)
            TextButton(
              onPressed: notices.any((n) => !n.isRead) ? _markAllRead : null,
              child: Text(context.tr('mark_all_read')),
            ),
          const SizedBox(width: 8),
        ],
      ),
      // Phone width on a wide window, like the wireframe.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: switch (async) {
              AsyncValue(hasValue: true) when notices.isNotEmpty => _list(
                notices,
              ),
              AsyncValue(hasValue: true) => StatusView(
                icon: const Emoji('\u{1F4E2}', size: 34),
                title: context.tr('empty_title'),
                body: context.tr('empty_body'),
              ),
              AsyncValue(hasError: true) => StatusView(
                icon: Icon(
                  Icons.warning_amber_rounded,
                  size: 32,
                  color: context.scheme.onSurfaceVariant,
                ),
                danger: true,
                title: context.tr('error_title'),
                body: context.tr('error_body'),
                onRetry: _ctrl.retry,
              ),
              _ => const SkeletonList(),
            },
          ),
        ),
      ),
    );
  }

  Widget _list(List<Notice> all) {
    final t = context.tokens;
    final unreadCount = all.where((n) => !n.isRead).length;
    final visible = [
      for (final n in all)
        if (switch (_filter) {
          'all' => true,
          // An opened notice stays in Unread until closed, so it doesn't vanish mid-read.
          'unread' => !n.isRead || _expanded.contains(n.id),
          final c => n.category == c,
        })
          n,
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(t.lg, 0, t.lg, t.md),
          child: Wrap(
            spacing: 6,
            runSpacing: t.sm,
            children: [
              for (final f in _filters)
                FilterPill(
                  label: context.tr('filter.$f'),
                  selected: _filter == f,
                  count: f == 'unread' ? unreadCount : null,
                  onTap: () => setState(() => _filter = f),
                ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? StatusView(
                  icon: const Emoji('\u{1F4E2}', size: 34),
                  title: context.tr(
                    _filter == 'unread' ? 'caught_up_title' : 'empty_title',
                  ),
                  body: context.tr(
                    _filter == 'unread' ? 'caught_up_body' : 'empty_body',
                  ),
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(t.lg, 0, t.lg, 48),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => SizedBox(height: t.sm),
                  itemBuilder: (_, i) {
                    final n = visible[i];
                    return Dismissible(
                      key: ValueKey(n.id),
                      // The card stays in the list; the swipe only flips its flag.
                      confirmDismiss: (_) async {
                        _swipe(n);
                        return false;
                      },
                      background: _swipeBackground(n, Alignment.centerLeft),
                      secondaryBackground: _swipeBackground(
                        n,
                        Alignment.centerRight,
                      ),
                      child: NoticeCard(
                        notice: n,
                        expanded: _expanded.contains(n.id),
                        onTap: () => _open(n),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _swipeBackground(Notice n, Alignment side) {
    final t = context.tokens;
    return Container(
      alignment: side,
      padding: EdgeInsets.symmetric(horizontal: t.lg),
      decoration: BoxDecoration(
        color: context.scheme.primaryContainer,
        borderRadius: BorderRadius.circular(t.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: t.sm,
        children: [
          Icon(
            n.isRead
                ? Icons.mark_email_unread_outlined
                : Icons.mark_email_read_outlined,
            color: context.scheme.primary,
          ),
          Text(
            context.tr(n.isRead ? 'swipe_unread' : 'swipe_read'),
            style: context.text.labelLarge?.copyWith(
              color: context.scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _settings() {
    void arm(VoidCallback set) {
      Navigator.pop(context);
      set();
      _snack('debug_armed');
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(context.tr('switch_language')),
              onTap: () {
                Navigator.pop(context);
                context.setLocale(
                  Locale(context.locale.languageCode == 'bn' ? 'en' : 'bn'),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined),
              title: Text(
                context.tr(
                  themeMode.value == ThemeMode.dark
                      ? 'light_mode'
                      : 'dark_mode',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                themeMode.value = themeMode.value == ThemeMode.dark
                    ? ThemeMode.light
                    : ThemeMode.dark;
              },
            ),
            if (kDebugMode) ...[
              ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: Text(context.tr('debug_fail_load')),
                onTap: () => arm(() => DebugFailures.failNextLoad = true),
              ),
              ListTile(
                leading: const Icon(Icons.sync_problem_outlined),
                title: Text(context.tr('debug_fail_save')),
                onTap: () => arm(() => DebugFailures.failNextSave = true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
