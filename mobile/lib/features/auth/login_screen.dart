import 'package:flutter/material.dart';

import '../../design.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authService,
    required this.onLogin,
    required this.onRegister,
    this.onForgotPassword,
    this.resetSucceeded = false,
    required this.onLanguageChanged,
    this.notice,
  });

  final AuthService authService;
  final ValueChanged<AuthUser> onLogin;
  final VoidCallback onRegister;
  final ValueChanged<String>? onForgotPassword;
  final bool resetSucceeded;
  final String? notice;
  final ValueChanged<Locale> onLanguageChanged;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _loading) return;

    setState(() {
      _error = null;
      _loading = true;
    });

    try {
      final user = await widget.authService.login(
        email: _email.text,
        password: _password.text,
      );

      if (mounted) widget.onLogin(user);
    } catch (error) {
      if (mounted) {
        setState(() => _error = friendlyAuthError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: 'Language / ভাষা',
                          icon: const Icon(Icons.language),
                          onSelected: (value) {
                            widget.onLanguageChanged(Locale(value));
                          },
                          itemBuilder: (context) {
                            final currentLanguage = Localizations.localeOf(
                              context,
                            ).languageCode;

                            return [
                              CheckedPopupMenuItem<String>(
                                value: 'en',
                                checked: currentLanguage == 'en',
                                child: const Text('English'),
                              ),
                              CheckedPopupMenuItem<String>(
                                value: 'bn',
                                checked: currentLanguage == 'bn',
                                child: const Text('বাংলা'),
                              ),
                            ];
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Icon(
                      Icons.health_and_safety_rounded,
                      color: AppPalette.primary,
                      size: 76,
                    ),

                    Text(
                      t.appTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.navy,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      t.loginSubtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppPalette.muted),
                    ),

                    const SizedBox(height: 28),

                    if (widget.resetSucceeded || widget.notice != null) ...[
                      InfoNotice(
                        widget.resetSucceeded ? t.resetSuccess : widget.notice!,
                      ),
                      const SizedBox(height: 18),
                    ],

                    if (_error != null) ...[
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 14),
                    ],

                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: t.email,
                        hintText: t.loginEmailHint,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (text) => (text == null || !text.contains('@'))
                          ? t.loginInvalidEmail
                          : null,
                    ),

                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: t.password,
                        hintText: t.loginPasswordHint,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() => _obscure = !_obscure);
                          },
                          icon: Icon(
                            _obscure ? Icons.visibility : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (text) => (text == null || text.isEmpty)
                          ? t.loginPasswordRequired
                          : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),

                    const SizedBox(height: 22),

                    if (widget.onForgotPassword != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _loading
                              ? null
                              : () => widget.onForgotPassword?.call(
                                  _email.text.trim(),
                                ),
                          child: Text(t.forgotPasswordLink),
                        ),
                      ),

                    const SizedBox(height: 8),

                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(t.login),
                    ),

                    const SizedBox(height: 8),

                    TextButton(
                      onPressed: _loading ? null : widget.onRegister,
                      child: Text(
                        '${t.createAccount} (${t.patient} / ${t.chw} / ${t.doctor})',
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 22),

                    InfoNotice(t.demoDataNotice),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
