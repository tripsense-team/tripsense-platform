import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/core/ui/review_rail.dart';
import 'package:trip/features/reviews/presentation/community_reviews_section.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildTripSenseTheme(),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: const [Locale('en')],
  locale: const Locale('en'),
  home: Scaffold(body: SizedBox(width: 232, height: 232, child: child)),
);

void main() {
  testWidgets('a review card shows its tags and the helpful button', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        ReviewRailCard(
          author: 'Linh',
          rating: '5',
          text: 'Lovely place with a quiet garden.',
          tags: const ['Couple', 'Scenic'],
          footer: TextButton(
            key: const Key('review-helpful-r1'),
            onPressed: () => tapped++,
            child: const Text('Helpful'),
          ),
        ),
      ),
    );

    expect(find.text('Couple'), findsOneWidget);
    expect(find.text('Scenic'), findsOneWidget);
    await tester.tap(find.byKey(const Key('review-helpful-r1')));
    expect(tapped, 1);
  });

  testWidgets('a review card without tags or footer stays plain', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const ReviewRailCard(author: 'Linh', text: 'Nice.')),
    );

    expect(find.text('Nice.'), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
  });

  test('every companion and highlight tag has a label', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (final tag in [...reviewCompanionTypes, ...reviewHighlightTypes]) {
      expect(reviewTagLabel(l10n, tag), isNot(tag));
    }
  });
}
