import 'package:arise/features/admin/domain/admin_rules.dart';
import 'package:arise/features/admin/presentation/admin_hair_page.dart';
import 'package:arise/features/admin/presentation/admin_page.dart';
import 'package:arise/features/avatar/domain/hair_fit.dart';
import 'package:arise/features/avatar/presentation/hair_fit_providers.dart';
import 'package:arise/features/avatar/presentation/sprite_character_renderer.dart';
import 'package:arise/features/profile/presentation/profile_providers.dart';
import 'package:arise/features/progression/presentation/progression_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_hair_fit_store.dart';
import '../../../helpers/provider_app.dart';
import '../../../helpers/test_app.dart';

void main() {
  testWidgets('le mode admin ajoute de l’XP au héros', (tester) async {
    final container = createTestContainer();
    await container.read(profileRepositoryProvider).saveProfile(sampleProfile);
    await tester.pumpWithContainer(container, const AdminPage());
    await tester.pumpAndSettle();

    await tester.tap(find.text('+${AdminAmounts.xp} XP'));
    await tester.pumpAndSettle();

    final state = container.read(progressionControllerProvider).value?.state;
    expect(state?.totalXp, AdminAmounts.xp);
    expect(find.textContaining('Fait'), findsOneWidget);
    await tester.unmountApp();
  });

  testWidgets('une coiffure se déplace en direct puis s’enregistre', (
    tester,
  ) async {
    final store = FakeHairFitStore();
    final container = createTestContainer(hairFits: store);
    addTearDown(() => SpriteAtlas.hairFits.value = const HairFits());
    await tester.runAsync(() => container.read(hairFitEditorProvider.future));
    await tester.pumpWithContainer(container, const AdminHairPage());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byKey(AdminHairPage.rightKey), 200);
    await tester.tap(find.byKey(AdminHairPage.rightKey));
    await tester.pumpAndSettle();
    expect(SpriteAtlas.hairFits.value.entries.values.single.dx, 1);
    expect(store.saved.entries, isEmpty);

    await tester.scrollUntilVisible(find.byKey(AdminHairPage.saveKey), 200);
    await tester.tap(find.byKey(AdminHairPage.saveKey));
    await tester.pumpAndSettle();
    expect(store.saved.entries.values.single.dx, 1);
    await tester.unmountApp();
  });
}
