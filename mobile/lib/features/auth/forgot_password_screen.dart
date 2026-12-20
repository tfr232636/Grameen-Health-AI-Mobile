import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../design.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';

enum _ResetError { invalidEmail, rateLimited, network, unexpected }

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.authService,
    required this.onBack,
    required this.onCodeRequested,
    required this.onLanguageChanged,
    this.initialEmail = '',
  });

  final AuthService authService;
  final VoidCallback onBack;
  final ValueChanged<String> onCodeRequested;
  final ValueChanged<Locale> onLanguageChanged;
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _email;

  bool _loading = false;
  _ResetError? _error;

  @override
  void initState() {
    super.initState();

    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? _errorMessage(AppLocalizations t) {
    return switch (_error) {
      _ResetError.invalidEmail => t.resetEmailInvalid,
      _ResetError.rateLimited => t.resetRateLimited,
      _ResetError.network => t.resetNetworkError,
      _ResetError.unexpected => t.resetUnexpectedError,
      null => null,
    };
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    final email = _email.text.trim();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.authService.forgotPassword(email: email);

      if (!mounted) return;

      widget.onCodeRequested(email);
    } on DioException catch (error) {
      if (!mounted) return;

      final status = error.response?.statusCode;

      setState(() {
        if (status == 429) {
          _error = _ResetError.rateLimited;
        } else if (status == 400) {
          _error = _ResetError.invalidEmail;
        } else if (error.response == null) {
          _error = _ResetError.network;
        } else {
          _error = _ResetError.unexpected;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _ResetError.unexpected;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    final languageCode = Localizations.localeOf(context).languageCode;

    final errorMessage = _errorMessage(t);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: _loading ? null : widget.onBack,
                          tooltip: t.resetBackToLogin,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.language),
                          onSelected: (value) {
                            widget.onLanguageChanged(Locale(value));
                          },
                          itemBuilder: (context) => [
                            CheckedPopupMenuItem<String>(
                              value: 'en',
                              checked: languageCode == 'en',
                              child: const Text('English'),
                            ),
                            CheckedPopupMenuItem<String>(
                              value: 'bn',
                              checked: languageCode == 'bn',
                              child: const Text('বাংলা'),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    const CircleAvatar(
                      radius: 42,
                      backgroundColor: Color(0xFFDCFCE7),
                      child: Icon(
                        Icons.lock_reset_rounded,
                        color: AppPalette.primary,
                        size: 48,
                      ),
                    ),

                    const SizedBox(height: 22),

                    Text(
                      t.resetEmailTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.navy,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      t.resetEmailDescription,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppPalette.muted,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 30),

                    if (errorMessage != null) ...[
                      Text(
                        errorMessage,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    TextFormField(
                      controller: _email,
                      enabled: !_loading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      maxLength: 150,
                      decoration: InputDecoration(
                        labelText: t.resetEmailLabel,
                        hintText: t.loginEmailHint,
                        counterText: '',
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email);

                        if (!valid || email.length > 150) {
                          return t.resetEmailInvalid;
                        }

                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),

                    const SizedBox(height: 22),

                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(t.resetSendCode),
                    ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: _loading ? null : widget.onBack,
                      child: Text(t.resetBackToLogin),
                    ),

                    const SizedBox(height: 20),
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
