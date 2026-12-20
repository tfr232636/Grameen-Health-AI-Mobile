import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grameen_health_ai_mobile/features/auth/auth_service.dart';
import 'package:grameen_health_ai_mobile/features/auth/login_screen.dart';
import 'package:grameen_health_ai_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('Login screen contains real authentication fields', (
    tester,
  ) async {
    String? recoveryEmail;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LoginScreen(
          authService: AuthService(),
          onLogin: (_) {},
          onRegister: () {},
          onLanguageChanged: (_) {},
          onForgotPassword: (email) {
            recoveryEmail = email;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);

    expect(find.byType(TextFormField), findsNWidgets(2));

    final fields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();

    expect(fields.length, 2);
    expect(fields[0].keyboardType, TextInputType.emailAddress);
    expect(fields[1].obscureText, isTrue);

    await tester.enterText(
      find.byType(TextFormField).first,
      'patient.test@example.com',
    );

    await tester.ensureVisible(find.text('Forgot Password?'));
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(recoveryEmail, 'patient.test@example.com');
    expect(tester.takeException(), isNull);
  });
}
