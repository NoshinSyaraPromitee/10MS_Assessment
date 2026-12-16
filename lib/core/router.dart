import 'package:go_router/go_router.dart';

import '../features/notices/presentation/notices_screen.dart';

/// One route only: the brief asks for a single screen and no detail page.
final appRouter = GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const NoticesScreen())],
);
