import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'database/database_paths.dart';
import 'pages/chapter_page.dart';
import 'pages/database_manager_page.dart';
import 'pages/home_page.dart';
import 'pages/review_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'pages/stats_page.dart';
import 'pages/study_page.dart';
import 'pages/wrong_book_page.dart';
import 'services/app_store.dart';
import 'services/init_sqlite.dart';
import 'services/study_service.dart';
import 'models/deck_request.dart';
import 'design_system/tokens/colors.dart';
import 'design_system/tokens/typography.dart';
import 'design_system/tokens/radius.dart';

class LocalStudyCardsApp extends StatefulWidget {
  const LocalStudyCardsApp({super.key});

  @override
  State<LocalStudyCardsApp> createState() => _LocalStudyCardsAppState();
}

class _LocalStudyCardsAppState extends State<LocalStudyCardsApp> {
  late final Future<AppBootstrap> _bootstrapFuture = _bootstrap();

  Future<AppBootstrap> _bootstrap() async {
    final paths = await AppPaths.create();
    final store = await AppStore.create(paths);
    final service = StudyService(paths);
    await initSqliteWeb(service);
    return AppBootstrap(paths: paths, store: store, studyService: service);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppBootstrap>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: snapshot.hasError
                    ? Text('启动失败：${snapshot.error}')
                    : const CircularProgressIndicator(),
              ),
            ),
          );
        }

        final bootstrap = snapshot.data!;
        return AppScope(
          paths: bootstrap.paths,
          store: bootstrap.store,
          studyService: bootstrap.studyService,
          child: AnimatedBuilder(
            animation: bootstrap.store,
            builder: (context, _) {
              final settings = bootstrap.store.settings;

              // 使用 Material 3 Expressive 设计语言风格
              // 强调 indigo 色系，更符合 Google 官方设计引导
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                title: '题库记忆',
                themeMode: settings.themeModeValue,
                theme: ThemeData(
                  useMaterial3: true,
                  colorScheme: AppColors.lightScheme,
                  textTheme: AppTypography.createTextTheme(ThemeData.light().textTheme),
                  fontFamilyFallback: const ['PingFang SC', 'Microsoft YaHei', 'Heiti SC', 'sans-serif'],
                  visualDensity: VisualDensity.standard,
                  appBarTheme: const AppBarTheme(
                    centerTitle: false,
                    scrolledUnderElevation: 2,
                    backgroundColor: Colors.transparent,
                  ),
                  cardTheme: CardThemeData(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.xlBorder,
                      side: BorderSide(color: Colors.grey.withOpacity(0.15), width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                  ),
                  filledButtonTheme: FilledButtonThemeData(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  chipTheme: ChipThemeData(
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdBorder,
                    ),
                  ),
                  navigationBarTheme: NavigationBarThemeData(
                    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                    height: 80,
                    elevation: 0,
                    indicatorColor: AppColors.lightScheme.primary.withOpacity(0.1),
                  ),
                ),
                darkTheme: ThemeData(
                  useMaterial3: true,
                  colorScheme: AppColors.darkScheme,
                  textTheme: AppTypography.createTextTheme(ThemeData.dark().textTheme),
                  fontFamilyFallback: const ['PingFang SC', 'Microsoft YaHei', 'Heiti SC', 'sans-serif'],
                  scaffoldBackgroundColor: AppColors.darkScheme.surface,
                  appBarTheme: const AppBarTheme(
                    centerTitle: false,
                    scrolledUnderElevation: 2,
                    backgroundColor: Colors.transparent,
                  ),
                  cardTheme: CardThemeData(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.xlBorder,
                      side: BorderSide(color: Colors.white.withOpacity(0.1), width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                  ),
                  filledButtonTheme: FilledButtonThemeData(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  chipTheme: ChipThemeData(
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdBorder,
                    ),
                  ),
                ),
                builder: (context, child) {
                  final mediaQuery = MediaQuery.of(context);
                  return MediaQuery(
                    data: mediaQuery.copyWith(
                      textScaler: TextScaler.linear(settings.fontScale),
                    ),
                    child: child ?? const SizedBox.shrink(),
                  );
                },
                routes: {
                  '/': (_) => const HomePage(),
                  '/chapters': (_) => const ChapterPage(),
                  '/database': (_) => const DatabaseManagerPage(),
                  '/review': (_) => const ReviewPage(),
                  '/wrong': (_) => const WrongBookPage(),
                  '/search': (_) => const SearchPage(),
                  '/settings': (_) => const SettingsPage(),
                  '/stats': (_) => const StatsPage(),
                },
                onGenerateRoute: (routeSettings) {
                  if (routeSettings.name == '/study') {
                    final request = routeSettings.arguments as DeckRequest? ?? DeckRequest.newCards();
                    return MaterialPageRoute<void>(
                      builder: (_) => StudyPage(request: request),
                    );
                  }
                  return null;
                },
              );
            },
          ),
        );
      },
    );
  }
}

class AppBootstrap {
  const AppBootstrap({
    required this.paths,
    required this.store,
    required this.studyService,
  });

  final AppPaths paths;
  final AppStore store;
  final StudyService studyService;
}
