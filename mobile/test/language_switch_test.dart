import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grameen_health_ai_mobile/features/auth/auth_service.dart';
import 'package:grameen_health_ai_mobile/features/auth/login_screen.dart';
import 'package:grameen_health_ai_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('Login supports English and Bengali switching', (tester) async {
    Locale locale = const Locale('en');

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LoginScreen(
              authService: AuthService(),
              onLogin: (_) {},
              onRegister: () {},
              onLanguageChanged: (selectedLocale) {
                setState(() {
                  locale = selectedLocale;
                });
              },
            ),
          );
        },
      ),
    );

    await tester.pumpAndSettle();

    final en = await AppLocalizations.delegate.load(const Locale('en'));

    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(en.email), findsOneWidget);
    expect(find.text(en.login), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is CheckedPopupMenuItem<String> && widget.value == 'bn',
      ),
    );

    await tester.pumpAndSettle();

    expect(locale.languageCode, 'bn');
    expect(find.text(bn.email), findsOneWidget);
    expect(find.text(bn.password), findsOneWidget);
    expect(find.text(bn.login), findsOneWidget);
    expect(find.text(en.email), findsNothing);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is CheckedPopupMenuItem<String> && widget.value == 'en',
      ),
    );

    await tester.pumpAndSettle();

    expect(locale.languageCode, 'en');
    expect(find.text(en.email), findsOneWidget);
    expect(find.text(en.login), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
