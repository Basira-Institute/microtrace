import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microtrace/app/app.dart';
import 'package:microtrace/app/theme/app_colors.dart';
import 'package:microtrace/app/theme/app_theme.dart';
import 'package:microtrace/features/capture/capture_workspace_screen.dart';
import 'package:microtrace/features/sessions/new_session_screen.dart';
import 'package:microtrace/features/sessions/session_history_screen.dart';
import 'package:microtrace/shared/models/session.dart';
import 'package:microtrace/shared/services/session_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('settings sheet selects and persists Daylight light mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MicrotraceApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Workstation settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daylight'));
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme?.brightness, Brightness.light);
    expect(materialApp.theme?.scaffoldBackgroundColor, AppColors.lightBg);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('microtrace_theme_mode'), AppThemeMode.light.index);
  });

  testWidgets('key screens render cleanly in light mode without overflow', (
    WidgetTester tester,
  ) async {
    for (final screen in const [
      NewSessionScreen(),
      SessionHistoryScreen(),
      CaptureWorkspaceScreen(sessionId: 'light_mode_sess'),
    ]) {
      final container = ProviderContainer();
      container.read(sessionRepositoryProvider.notifier).state = [
        MicroscopySession(
          id: 'light_mode_sess',
          title: 'Light Mode Test Session',
          specimenCode: 'MYC-2026-LM',
          specimenType: 'KOH Wet Mount',
          moduleId: 'module_mycology_v1',
          moduleName: 'Fungal Patch Classification',
          captureProfile: '40x Achromat',
          createdAt: DateTime(2026, 12, 9),
        ),
      ];
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    }
  });
}
