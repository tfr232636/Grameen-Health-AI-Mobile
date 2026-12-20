import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';

enum _OtpError { invalidOtp, rateLimited, network, unexpected }

class VerifyOtpScreen extends StatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.authService,
    required this.email,
    required this.onBack,
    required this.onVerified,
    required this.onLanguageChanged,
  });

  final AuthService authService;
  final String email;
  final VoidCallback onBack;
  final ValueChanged<String> onVerified;
  final ValueChanged<Locale> onLanguageChanged;

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otp = TextEditingController();

  Timer? _timer;
  DateTime? _resendAvailableAt;

  int _remainingSeconds = 60;

  bool _verifying = false;
  bool _resending = false;
  bool _showNotice = true;

  _OtpError? _error;

  bool get _busy => _verifying || _resending;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();

    _remainingSeconds = 60;

    _resendAvailableAt = DateTime.now().add(const Duration(seconds: 60));

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final milliseconds = _resendAvailableAt!
          .difference(DateTime.now())
          .inMilliseconds;

      final remaining = milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();

      setState(() {
        _remainingSeconds = remaining;
      });

      if (remaining == 0) {
        timer.cancel();
      }
    });
  }

  String get _countdown {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');

    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    super.dispose();
  }

  String? _errorMessage(AppLocalizations t) {
    return switch (_error) {
      _OtpError.invalidOtp => t.resetInvalidOtp,
      _OtpError.rateLimited => t.resetRateLimited,
      _OtpError.network => t.resetNetworkError,
      _OtpError.unexpected => t.resetUnexpectedError,
      null => null,
    };
  }

  _OtpError _mapError(DioException error, {required bool verifying}) {
    final status = error.response?.statusCode;

    if (status == 429) {
      return _OtpError.rateLimited;
    }

    if (status == 400 && verifying) {
      return _OtpError.invalidOtp;
    }

    if (error.response == null) {
      return _OtpError.network;
    }

    return _OtpError.unexpected;
  }

  Future<void> _verify() async {
    if (_busy || !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _verifying = true;
      _error = null;
      _showNotice = false;
    });

    try {
      final resetToken = await widget.authService.verifyResetOtp(
        email: widget.email,
        otp: _otp.text.trim(),
      );

      if (!mounted) return;

      _otp.clear();

      widget.onVerified(resetToken);
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = _mapError(error, verifying: true);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _OtpError.unexpected;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _verifying = false;
        });
      }
    }
  }

  Future<void> _resend() async {
    if (_busy || _remainingSeconds > 0) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _resending = true;
      _error = null;
      _showNotice = false;
    });

    try {
      await widget.authService.forgotPassword(email: widget.email);

      if (!mounted) return;

      _otp.clear();
      _formKey.currentState?.reset();

      setState(() {
        _showNotice = true;
        _startCooldown();
      });
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = _mapError(error, verifying: false);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _OtpError.unexpected;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _resending = false;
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
                          onPressed: _busy ? null : widget.onBack,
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
                        Icons.verified_user_outlined,
                        color: AppPalette.primary,
                        size: 48,
                      ),
                    ),

                    const SizedBox(height: 22),

                    Text(
                      t.resetVerifyTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.navy,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      t.resetVerifyDescription,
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

                    const SizedBox(height: 24),

                    if (_showNotice) ...[
                      InfoNotice(t.resetRequestNotice),
                      const SizedBox(height: 16),
                    ],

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
                      controller: _otp,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        letterSpacing: 8,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText: t.resetOtpLabel,
                        hintText: '000000',
                        counterText: '',
                        prefixIcon: const Icon(Icons.pin_outlined),
                      ),
                      validator: (value) {
                        if (!RegExp(r'^[0-9]{6}$').hasMatch(value ?? '')) {
                          return t.resetOtpInvalid;
                        }

                        return null;
                      },
                      onFieldSubmitted: (_) => _verify(),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      t.resetCodeValidity,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppPalette.muted,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 22),

                    FilledButton(
                      onPressed: _busy ? null : _verify,
                      child: _verifying
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(t.resetVerifyCode),
                    ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: _busy || _remainingSeconds > 0
                          ? null
                          : _resend,
                      child: _resending
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _remainingSeconds > 0
                                  ? '${t.resetResendCode} ($_countdown)'
                                  : t.resetResendCode,
                            ),
                    ),

                    if (_remainingSeconds > 0)
                      Text(
                        t.resetResendNotice,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppPalette.muted,
                          fontSize: 12,
                        ),
                      ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: _busy ? null : widget.onBack,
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
