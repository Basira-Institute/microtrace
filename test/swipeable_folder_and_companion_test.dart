import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microtrace/app/theme/app_theme.dart';
import 'package:microtrace/core/widgets/ai_edge_companion.dart';
import 'package:microtrace/core/widgets/folder_card.dart';
import 'package:microtrace/core/widgets/pet_sprite_view.dart';
import 'package:microtrace/core/widgets/swipeable_folder_card.dart';
import 'package:microtrace/shared/services/pet_companion_provider.dart';

void main() {
  testWidgets(
    'AiEdgeCompanion and interactive AiCompanionAvatar default to Aiko',
    (tester) async {
      var opened = false;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Stack(
                children: [
                  const Center(
                    child: AiCompanionAvatar(size: 104, interactive: true),
                  ),
                  AiEdgeCompanion(onOpen: () => opened = true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AiEdgeCompanion), findsOneWidget);
      expect(find.byType(AiCompanionAvatar), findsOneWidget);
      expect(find.byType(PetSpriteView), findsNWidgets(2));
      expect(find.text('Wave'), findsOneWidget);
      expect(find.text('Walk'), findsOneWidget);
      expect(find.text('Jump'), findsOneWidget);
      expect(find.text('Inspect'), findsOneWidget);

      await tester.tap(find.text('Wave'));
      await tester.pump();
      expect(find.text('Hey there!'), findsOneWidget);

      await tester.tap(find.byTooltip('Local AI copilot'));
      expect(opened, isTrue);
    },
  );

  test(
    'companionPetProvider defaults to aiko and includes all 22 characters',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(companionPetProvider).id, 'aiko');
      expect(kCompanionPets.length, 22);
    },
  );

  testWidgets('SwipeableSessionFolder reveals Edit and Delete on left/right', (
    tester,
  ) async {
    var editCount = 0;
    var deleteCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: SwipeableSessionFolder(
                onEdit: () => editCount++,
                onDelete: () => deleteCount++,
                child: const FolderCard(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('SPEC-TEST-01'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Swipe left to reveal Edit & Delete
    await tester.drag(find.text('SPEC-TEST-01'), const Offset(-160, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('folder_action_edit')), findsOneWidget);
    expect(find.byKey(const ValueKey('folder_action_delete')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('folder_action_edit')));
    await tester.pumpAndSettle();
    expect(editCount, 1);

    // Swipe right to reveal Edit & Delete
    await tester.drag(find.text('SPEC-TEST-01'), const Offset(160, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('folder_action_delete')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('folder_action_delete')));
    await tester.pumpAndSettle();
    expect(deleteCount, 1);
  });
}
