import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../design.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';

enum _ResetPasswordError {
  invalidToken,
  passwordRejected,
  rateLimited,
  network,
  unexpected,
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.authService,
    required this.email,
    required this.resetToken,
    required this.onBack,
    required this.onResetSuccess,
    required this.onLanguageChanged,
  });

  final AuthService authService;
  final String email;
  final String resetToken;

  final VoidCallback onBack;
  final VoidCallback onResetSuccess;
  final ValueChanged<Locale> onLanguageChanged;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  _ResetPasswordError? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _errorMessage(AppLocalizations t) {
    return switch (_error) {
      _ResetPasswordError.invalidToken => t.resetInvalidToken,
      _ResetPasswordError.passwordRejected => t.resetPasswordRejected,
      _ResetPasswordError.rateLimited => t.resetRateLimited,
      _ResetPasswordError.network => t.resetNetworkError,
      _ResetPasswordError.unexpected => t.resetUnexpectedError,
      null => null,
    };
  }

  _ResetPasswordError _mapError(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;

    if (status == 429) {
      return _ResetPasswordError.rateLimited;
    }

    if (error.response == null) {
      return _ResetPasswordError.network;
    }

    if (status == 400 && data is Map) {
      if (data.containsKey('new_password') ||
          data.containsKey('confirm_password')) {
        return _ResetPasswordError.passwordRejected;
      }

      if (data.containsKey('detail') || data.containsKey('reset_token')) {
        return _ResetPasswordError.invalidToken;
      }
    }

    return _ResetPasswordError.unexpected;
  }

  Future<void> _submit() async {
    if (_loading ||
        _error == _ResetPasswordError.invalidToken ||
        !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.authService.resetPassword(
        email: widget.email,
        resetToken: widget.resetToken,
        newPassword: _password.text,
        confirmPassword: _confirmPassword.text,
      );

      if (!mounted) return;

      _password.clear();
      _confirmPassword.clear();

      widget.onResetSuccess();
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = _mapError(error);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _ResetPasswordError.unexpected;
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

    final invalidSession = _error == _ResetPasswordError.invalidToken;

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
                          tooltip: t.resetStartOver,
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
                      t.resetNewPasswordTitle,
                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.navy,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      t.resetNewPasswordDescription,
                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        fontSize: 15,
                        color: AppPalette.muted,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      widget.email,
                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        color: AppPalette.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 26),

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
                      controller: _password,

                      enabled: !_loading && !invalidSession,

                      obscureText: _obscurePassword,
                      autocorrect: false,
                      enableSuggestions: false,

                      textInputAction: TextInputAction.next,

                      autofillHints: const [AutofillHints.newPassword],

                      decoration: InputDecoration(
                        labelText: t.resetNewPasswordLabel,

                        prefixIcon: const Icon(Icons.lock_outline),

                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? t.resetShowPassword
                              : t.resetHidePassword,

                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },

                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),

                      validator: (value) {
                        final length = (value ?? '').runes.length;

                        if (length < 8 || length > 128) {
                          return t.resetPasswordInvalid;
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _confirmPassword,

                      enabled: !_loading && !invalidSession,

                      obscureText: _obscureConfirmPassword,
                      autocorrect: false,
                      enableSuggestions: false,

                      textInputAction: TextInputAction.done,

                      decoration: InputDecoration(
                        labelText: t.resetConfirmPasswordLabel,

                        prefixIcon: const Icon(Icons.lock_outline),

                        suffixIcon: IconButton(
                          tooltip: _obscureConfirmPassword
                              ? t.resetShowPassword
                              : t.resetHidePassword,

                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },

                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),

                      validator: (value) {
                        final length = (value ?? '').runes.length;

                        if (length < 8 || length > 128) {
                          return t.resetPasswordInvalid;
                        }

                        if (value != _password.text) {
                          return t.resetPasswordMismatch;
                        }

                        return null;
                      },

                      onFieldSubmitted: (_) => _submit(),
                    ),

                    const SizedBox(height: 16),

                    InfoNotice(t.resetPasswordRules),

                    const SizedBox(height: 22),

                    FilledButton(
                      onPressed: _loading || invalidSession ? null : _submit,

                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,

                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(t.resetSubmit),
                    ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: _loading ? null : widget.onBack,

                      child: Text(t.resetStartOver),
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
