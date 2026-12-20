import 'package:flutter/material.dart';
import '../../design.dart';
import '../../l10n/app_localizations.dart';
import 'auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
  super.key,
  required this.authService,
  required this.onBack,
  required this.onRegistered,
  required this.onLanguageChanged,
});

  final AuthService authService;
  final VoidCallback onBack;
  final ValueChanged<String> onRegistered;
  final ValueChanged<Locale> onLanguageChanged;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _key = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _bmdc = TextEditingController();
  final _specialization = TextEditingController();
  String _role = 'patient';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    _bmdc.dispose();
    _specialization.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate() || _loading) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final message = await widget.authService.register(
  name: _name.text,
  email: _email.text,
  phone: _phone.text,
  password: _password.text,
  role: _role,
  bmdcRegistrationNumber:
      _role == 'doctor' ? _bmdc.text : null,
  specialization:
      _role == 'doctor' ? _specialization.text : null,
);

      if (mounted) widget.onRegistered(message);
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
      appBar: AppBar(
  title: Text(t.register),
  leading: IconButton(
    icon: const Icon(Icons.arrow_back),
    onPressed: widget.onBack,
  ),
  actions: [
    PopupMenuButton<String>(
      tooltip: 'Language / ভাষা',
      icon: const Icon(Icons.language),
      onSelected: (value) {
        widget.onLanguageChanged(Locale(value));
      },
      itemBuilder: (context) {
        final currentLanguage =
            Localizations.localeOf(context).languageCode;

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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _key,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t.registerSubtitle,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.navy,
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 12),
                    ],

                    TextFormField(
                      controller: _name,
                      decoration: InputDecoration(
                        labelText: t.fullName,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? t.registerFieldRequired
                              : null,
                    ),

                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: t.email,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (value) =>
                          value == null || !value.contains('@')
                              ? t.registerInvalidEmail
                              : null,
                    ),

                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: t.registerPhoneOptional,
                        prefixIcon: const Icon(Icons.phone_outlined),
                      ),
                    ),

                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: t.selectRole,
                        prefixIcon: const Icon(Icons.people_outline),
                      ),
                      items: [
  DropdownMenuItem<String>(
    value: 'patient',
    child: Text(t.patient),
  ),
  DropdownMenuItem<String>(
    value: 'chw',
    child: Text(t.chw),
  ),
  DropdownMenuItem<String>(
  value: 'doctor',
  child: Text(t.doctor),
),
],
                      onChanged: _loading
                          ? null
                          : (value) {
                              setState(() {
                                _role = value ?? 'patient';
                              });
                            },
                    ),
if (_role == 'doctor') ...[
  TextFormField(
    controller: _bmdc,
    textCapitalization: TextCapitalization.characters,
    decoration: InputDecoration(
      labelText: t.registerBmdcNumber,
      prefixIcon: const Icon(Icons.badge_outlined),
    ),
    validator: (value) {
      if (value == null || value.trim().isEmpty) {
        return t.registerFieldRequired;
      }
      return null;
    },
  ),

  const SizedBox(height: 14),

  TextFormField(
    controller: _specialization,
    decoration: InputDecoration(
      labelText: t.registerSpecialization,
      prefixIcon: const Icon(Icons.medical_services_outlined),
    ),
    validator: (value) {
      if (value == null || value.trim().isEmpty) {
        return t.registerFieldRequired;
      }
      return null;
    },
  ),

  const SizedBox(height: 14),
],
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: t.registerPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (value) =>
                          (value?.length ?? 0) < 8
                              ? t.registerPasswordTooShort
                              : null,
                    ),

                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: t.confirmPassword,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (value) =>
                          value != _password.text
                              ? t.registerPasswordsDoNotMatch
                              : null,
                    ),

                    const SizedBox(height: 18),

                    if (_role == 'chw') ...[
  InfoNotice(t.registerChwApprovalNotice),
  const SizedBox(height: 14),
],

if (_role == 'doctor') ...[
  InfoNotice(t.registerDoctorApprovalNotice),
  const SizedBox(height: 14),
],

                    FilledButton(
       onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(t.register),
                    ),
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