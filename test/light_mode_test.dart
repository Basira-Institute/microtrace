import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microtrace/app/app.dart';
import 'package:microtrace/app/theme/app_colors.dart';
import 'package:microtrace/app/theme/app_theme.dart';
import 'package:microtrace/features/sessions/new_session_screen.dart';
import 'package:microtrace/features/sessions/session_history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard quick-toggle switches between Darkroom and Daylight', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MicrotraceApp()));
    await tester.pumpAndSettle();

    // Starts in dark mode by default.
    expect(find.byTooltip('Switch to Daylight mode'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to Daylight mode'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Switch to Darkroom mode'), findsOneWidget);
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme?.brightness, Brightness.light);
    expect(materialApp.theme?.scaffoldBackgroundColor, AppColors.lightBg);

    // Toggling again returns to Darkroom.
    await tester.tap(find.byTooltip('Switch to Darkroom mode'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to Daylight mode'), findsOneWidget);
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

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('microtrace_theme_mode'), AppThemeMode.light.index);
  });

  testWidgets('key screens render cleanly in light mode without overflow', (
    WidgetTester tester,
  ) async {
    for (final screen in const [NewSessionScreen(), SessionHistoryScreen()]) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    }
  });
}
