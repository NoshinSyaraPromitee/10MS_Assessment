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
    if (opening && !n.isRead) await _markRead(n.id);
  }

  Future<void> _markRead(String id) async {
    if (await _ctrl.markRead(id) || !mounted) return;
    setState(() => _expanded.remove(id)); // roll back: closed and unread
    _snack('save_failed', retry: () => _markRead(id));
  }

  Future<void> _markAllRead() async {
    if (!await _ctrl.markAllRead() && mounted) {
      _snack('save_all_failed', retry: _markAllRead);
    }
  }

  Future<void> _refresh() async {
    if (!await _ctrl.refresh() &&
        mounted &&
        ref.read(noticesControllerProvider).hasValue) {
      _snack('refresh_failed');
    }
  }

  void _snack(String key, {VoidCallback? retry}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.tr(key)),
          action: retry == null
              ? null
              : SnackBarAction(
                  label: context.tr('retry_action'),
                  onPressed: retry,
                ),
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
                  onTap: () => setState(() => _filter = f),
                ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? StatusView(
                  icon: const Emoji('\u{2705}', size: 34),
                  title: context.tr('caught_up_title'),
                  body: context.tr('caught_up_body'),
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(t.lg, 0, t.lg, 48),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => SizedBox(height: t.sm),
                  itemBuilder: (_, i) => NoticeCard(
                    key: ValueKey(visible[i].id),
                    notice: visible[i],
                    expanded: _expanded.contains(visible[i].id),
                    onTap: () => _open(visible[i]),
                  ),
                ),
        ),
      ],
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
