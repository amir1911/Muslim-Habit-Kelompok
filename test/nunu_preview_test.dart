import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_habit/features/mascot/models/costume_model.dart';
import 'package:muslim_habit/features/mascot/widgets/nunu_preview.dart';

void main() {
  testWidgets('NunuPreview renders base character and toggles peci accessory cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: NunuPreview(
              height: 240,
              equippedAccessories: ['peci'],
              animateFloating: false,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('nunu_accessory_peci')), findsOneWidget);
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images.length, 2);
    expect((images[0].image as AssetImage).assetName, AccessoryPaths.nunuBase);
    expect((images[1].image as AssetImage).assetName, AccessoryPaths.peciNunu);

    // Lepas peci (nonaktifkan aksesoris)
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: NunuPreview(
              height: 240,
              equippedAccessories: [],
              animateFloating: false,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('nunu_accessory_peci')), findsNothing);
    expect(tester.widgetList<Image>(find.byType(Image)).length, 1);
  });

  testWidgets('NunuPreview supports multiple simultaneous accessory layers sorted by zOrder', (
    WidgetTester tester,
  ) async {
    const testRegistry = <String, AccessoryLayerSpec>{
      'peci': AccessoryLayerSpec(
        id: 'peci',
        slot: AccessorySlot.head,
        assetPath: AccessoryPaths.peciNunu,
        leftFactor: 0.116,
        topFactor: -0.132,
        widthFactor: 0.50,
        heightFactor: 0.50,
        zOrder: 30,
      ),
      'syal': AccessoryLayerSpec(
        id: 'syal',
        slot: AccessorySlot.neck,
        assetPath: AccessoryPaths.syal,
        leftFactor: 0.18,
        topFactor: 0.35,
        widthFactor: 0.32,
        heightFactor: 0.25,
        zOrder: 10,
      ),
    };

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 140,
              height: 150,
              child: NunuPreview(
                height: 220,
                equippedAccessories: ['peci', 'syal'],
                accessoryRegistry: testRegistry,
                animateFloating: false,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('nunu_accessory_syal')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('nunu_accessory_peci')), findsOneWidget);

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images.length, 3);
    // Layer 0: base character, Layer 1: zOrder 10 (syal), Layer 2: zOrder 30 (peci)
    expect((images[0].image as AssetImage).assetName, AccessoryPaths.nunuBase);
    expect((images[1].image as AssetImage).assetName, AccessoryPaths.syal);
    expect((images[2].image as AssetImage).assetName, AccessoryPaths.peciNunu);
  });
}
