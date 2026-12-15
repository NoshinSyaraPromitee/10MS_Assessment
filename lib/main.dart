import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'features/notices/data/mock_api.dart';
import 'features/notices/data/notices_repository_impl.dart';
import 'features/notices/domain/notices_repository.dart';
import 'features/notices/presentation/notices_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  final dio = Dio(BaseOptions(baseUrl: 'https://notice101.mock'))
    ..httpClientAdapter = MockApi();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('bn')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: ProviderScope(
        // Riverpod 3 retries failed providers; we want the error view and a manual Retry.
        retry: (_, _) => null,
        overrides: [
          noticesRepositoryProvider.overrideWithValue(
            NoticesRepositoryImpl(dio, SharedPreferencesAsync()),
          ),
        ],
        child: const App(),
      ),
    ),
  );
}

final _router = GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const NoticesScreen())],
);

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.tr('app_title'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // Light like the wireframe. ThemeMode.system follows the device.
      themeMode: ThemeMode.light,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      routerConfig: _router,
    );
  }
}
