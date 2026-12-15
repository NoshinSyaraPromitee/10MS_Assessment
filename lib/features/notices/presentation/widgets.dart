import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme.dart';
import '../domain/notice.dart';

/// Unread: bold title + "New" label (not colour alone). Read: fades back.
/// Tap expands it in place.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.notice,
    required this.expanded,
    required this.onTap,
  });

  final Notice notice;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scheme = context.scheme;
    final lang = context.locale.languageCode;
    final unread = !notice.isRead;
    // Same emoji as the wireframe: loudspeaker, movie camera, page.
    final emoji = switch (notice.category) {
      'exams' => '\u{1F4E2}',
      'classes' => '\u{1F3A5}',
      'events' => '\u{1F4C5}',
      'fees' => '\u{1F9FE}',
      _ => '\u{1F4C4}',
    };

    return Semantics(
      button: true,
      expanded: expanded,
      label: unread ? context.tr('new_label') : null,
      child: AnimatedOpacity(
        opacity: unread || expanded ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: scheme.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radius),
            side: BorderSide(color: t.border),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(t.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: t.md,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Emoji(emoji, size: 22),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              notice.title(lang),
                              style: context.text.titleSmall?.copyWith(
                                fontWeight: unread || expanded
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${timeAgo(context, notice.publishedAt, DateTime.now())} · '
                              '${context.tr('category.${notice.category}')}',
                              style: context.text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (unread)
                        Text(
                          context.tr('new_label'),
                          style: context.text.labelLarge?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.topCenter,
                    child: !expanded
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: EdgeInsets.only(top: t.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: t.sm,
                              children: [
                                Text(
                                  notice.body(lang),
                                  style: context.text.bodyMedium?.copyWith(
                                    height: 1.4,
                                  ),
                                ),
                                if (notice.link case final link?)
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.attach_file,
                                      size: 18,
                                    ),
                                    label: Text(context.tr('attachment')),
                                    onPressed: () async {
                                      final messenger = ScaffoldMessenger.of(
                                        context,
                                      );
                                      final msg = context.tr('link_copied');
                                      await Clipboard.setData(
                                        ClipboardData(text: link),
                                      );
                                      messenger.showSnackBar(
                                        SnackBar(content: Text(msg)),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mock data only has a time of day ("09:45:00"). A time later than now
/// is taken as yesterday's.
String timeAgo(BuildContext context, String publishedAt, DateTime now) {
  final [h, m, ...] = [...publishedAt.split(':').map(int.tryParse), 0, 0];
  final at = DateTime(now.year, now.month, now.day, h ?? 0, m ?? 0);
  if (at.isAfter(now)) return context.tr('time.yesterday');
  final diff = now.difference(at);
  if (diff.inMinutes < 1) return context.tr('time.just_now');
  if (diff.inHours < 1) {
    return context.tr('time.minutes_ago', args: ['${diff.inMinutes}']);
  }
  return context.tr('time.hours_ago', args: ['${diff.inHours}']);
}

/// Filled when selected, outlined otherwise.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Unread count badge, shown when above zero.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.tokens.md,
              vertical: 3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Text(
                  label,
                  style: context.text.labelMedium?.copyWith(
                    fontSize: 13,
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                  ),
                ),
                if (count case final c? when c > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: selected ? scheme.onPrimary : scheme.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$c',
                      style: context.text.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected ? scheme.primary : scheme.onPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An emoji drawn at a fixed size, used for the wireframe's icons.
class Emoji extends StatelessWidget {
  const Emoji(this.char, {super.key, this.size = 22});

  final String char;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(char, style: TextStyle(fontSize: size, height: 1)),
  );
}

/// Empty, caught-up and error views. Scrollable so pull to refresh still works.
class StatusView extends StatelessWidget {
  const StatusView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.danger = false,
    this.onRetry,
  });

  final Widget icon;
  final String title;
  final String body;
  final bool danger;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final t = context.tokens;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: danger
                        ? scheme.error.withValues(alpha: 0.14)
                        : scheme.primaryContainer,
                    child: icon,
                  ),
                  SizedBox(height: t.lg),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (onRetry != null) ...[
                    SizedBox(height: t.md),
                    FilledButton(
                      onPressed: onRetry,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: context.text.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(context.tr('retry')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pulsing placeholder rows for the first load.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key});

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget box(double w, double h, double r) => FractionallySizedBox(
      widthFactor: w,
      child: Container(
        height: h,
        decoration: BoxDecoration(
          color: t.skeleton,
          borderRadius: BorderRadius.circular(r),
        ),
      ),
    );

    return Semantics(
      label: context.tr('loading'),
      child: FadeTransition(
        opacity: _pulse,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(t.lg),
          itemCount: 5,
          separatorBuilder: (_, _) => SizedBox(height: t.md),
          itemBuilder: (_, _) => Row(
            spacing: t.md,
            children: [
              SizedBox(width: 44, child: box(1, 44, 10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: t.sm,
                  children: [box(1, 12, 6), box(0.6, 10, 5)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
