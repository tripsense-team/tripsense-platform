import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip/features/places/domain/place.dart';
import 'package:trip/features/places/presentation/widgets/place_card.dart';

void main() {
  testWidgets('the compact scene keeps its icon in the middle', (tester) async {
    const place = Place(id: 'p1', name: 'Cham Museum', categories: ['museum']);
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox.square(
            dimension: 200,
            child: PlaceArt(place: place, compact: true),
          ),
        ),
      ),
    );
    expect(
      tester.getCenter(find.byType(Icon)),
      tester.getCenter(find.byType(PlaceArt)),
    );
  });
}
