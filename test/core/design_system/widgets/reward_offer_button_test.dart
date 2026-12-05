import 'package:arise/core/design_system/widgets/reward_offer_button.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('le bouton disparaît une fois la récompense obtenue', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpApp(
      RewardOfferButton(
        label: 'bonus',
        failedMessage: 'raté',
        doneMessage: 'reçu',
        onWatch: () async {
          calls++;
          return true;
        },
      ),
    );
    await tester.tap(find.text('Vidéo : bonus'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Vidéo : bonus'), findsNothing);
    expect(find.text('reçu'), findsOneWidget);
  });

  testWidgets('échec : le bouton reste et le message s’affiche', (
    tester,
  ) async {
    await tester.pumpApp(
      RewardOfferButton(
        label: 'bonus',
        failedMessage: 'raté',
        onWatch: () async => false,
      ),
    );
    await tester.tap(find.text('Vidéo : bonus'));
    await tester.pumpAndSettle();
    expect(find.text('Vidéo : bonus'), findsOneWidget);
    expect(find.text('raté'), findsOneWidget);
  });

  testWidgets('un Héros Soutien voit le bonus sans mention de vidéo', (
    tester,
  ) async {
    await tester.pumpApp(
      RewardOfferButton(
        label: 'bonus',
        failedMessage: 'raté',
        supporter: true,
        onWatch: () async => true,
      ),
    );
    expect(find.text('Bonus Soutien : bonus'), findsOneWidget);
    expect(find.text('Vidéo : bonus'), findsNothing);
  });
}
