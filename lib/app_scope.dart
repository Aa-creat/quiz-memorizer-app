import 'package:flutter/widgets.dart';

import 'database/database_paths.dart';
import 'services/app_store.dart';
import 'services/study_service.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.paths,
    required this.store,
    required this.studyService,
    required super.child,
  });

  final AppPaths paths;
  final AppStore store;
  final StudyService studyService;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    if (scope == null) {
      throw StateError('AppScope is not available in this context.');
    }
    return scope;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return paths != oldWidget.paths || store != oldWidget.store || studyService != oldWidget.studyService;
  }
}
