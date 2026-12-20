import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'admin_service.dart';

class AdminCreateDoctorScreen extends StatefulWidget {
  const AdminCreateDoctorScreen({super.key, required this.service});

  final AdminService service;

  @override
  State<AdminCreateDoctorScreen> createState() =>
      _AdminCreateDoctorScreenState();
}

class _AdminCreateDoctorScreenState extends State<AdminCreateDoctorScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _bmdc = TextEditingController();
  final _specialization = TextEditingController();

  bool _busy = false;
  bool _obscure = true;
  String? _error;

  static const _green = Color(0xFF15803D);

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _bmdc.dispose();
    _specialization.dispose();
    super.dispose();
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 400:
        case 409:
          return _tr(
            'Check all fields. Email or BMDC number may already exist.',
            'সব তথ্য পরীক্ষা করুন। ইমেইল বা BMDC নম্বর আগে থেকেই থাকতে পারে।',
          );

        case 401:
          return _tr(
            'Session expired. Please log in again.',
            'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।',
          );

        case 403:
          return _tr(
            'Administrator permission required.',
            'অ্যাডমিন অনুমতি প্রয়োজন।',
          );
      }
    }

    return _tr(
      'Account creation could not be confirmed. '
          'Check the user list before trying again.',
      'অ্যাকাউন্ট তৈরি নিশ্চিত করা যায়নি। '
          'আবার চেষ্টা করার আগে ব্যবহারকারীর তালিকা পরীক্ষা করুন।',
    );
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.service.createDoctor(
        name: _name.text,
        email: _email.text,
        phone: _phone.text,
        password: _password.text,
        bmdcRegistrationNumber: _bmdc.text,
        specialization: _specialization.text,
      );

      if (!mounted) return;

      _password.clear();
      _confirmPassword.clear();

      setState(() => _busy = false);

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = _errorMessage(error);
      });
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_busy,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator:
            validator ??
            (value) {
              if (requiredField && (value == null || value.trim().isEmpty)) {
                return _tr('This field is required.', 'এই তথ্যটি আবশ্যক।');
              }

              return null;
            },
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required bool confirmation,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_busy,
        obscureText: _obscure,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: confirmation
              ? _tr('Confirm Password', 'পাসওয়ার্ড নিশ্চিত করুন')
              : _tr('Password (8+ characters)', 'পাসওয়ার্ড (৮+ অক্ষর)'),
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            onPressed: _busy
                ? null
                : () => setState(() => _obscure = !_obscure),
            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
          ),
        ),
        validator: (value) {
          if (value == null || value.runes.length < 8) {
            return _tr(
              'Use at least 8 characters.',
              'কমপক্ষে ৮টি অক্ষর ব্যবহার করুন।',
            );
          }

          if (confirmation && value != _password.text) {
            return _tr('Passwords do not match.', 'পাসওয়ার্ড মিলছে না।');
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !_busy,
          title: Text(_tr('Create Doctor', 'চিকিৎসকের অ্যাকাউন্ট তৈরি')),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Color(0xFFDCFCE7),
                      child: Icon(
                        Icons.person_add_alt_1,
                        color: _green,
                        size: 40,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Text(
                    _tr('Create Doctor Account', 'নতুন চিকিৎসকের অ্যাকাউন্ট'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _green,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    _tr(
                      'Enter the account and professional details.',
                      'অ্যাকাউন্ট ও পেশাগত তথ্য প্রদান করুন।',
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 16),
                  ],

                  _field(
                    controller: _name,
                    label: _tr('Full Name', 'পূর্ণ নাম'),
                    icon: Icons.person_outline,
                  ),

                  _field(
                    controller: _email,
                    label: _tr('Email Address', 'ইমেইল ঠিকানা'),
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      final email = value?.trim() ?? '';

                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(email)) {
                        return _tr(
                          'Enter a valid email address.',
                          'সঠিক ইমেইল ঠিকানা দিন।',
                        );
                      }

                      return null;
                    },
                  ),

                  _field(
                    controller: _phone,
                    label: _tr('Phone Number (Optional)', 'ফোন নম্বর (ঐচ্ছিক)'),
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    requiredField: false,
                  ),

                  _field(
                    controller: _bmdc,
                    label: _tr(
                      'BMDC Registration Number',
                      'BMDC নিবন্ধন নম্বর',
                    ),
                    icon: Icons.verified_user_outlined,
                  ),

                  _field(
                    controller: _specialization,
                    label: _tr('Specialization', 'বিশেষজ্ঞ ক্ষেত্র'),
                    icon: Icons.medical_services_outlined,
                  ),

                  _passwordField(controller: _password, confirmation: false),

                  _passwordField(
                    controller: _confirmPassword,
                    confirmation: true,
                  ),

                  Card(
                    color: const Color(0xFFDCFCE7),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        _tr(
                          'Professional credentials must be '
                              'independently verified before account activation.',
                          'অ্যাকাউন্ট সক্রিয় করার আগে পেশাগত '
                              'তথ্য স্বাধীনভাবে যাচাই করতে হবে।',
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  FilledButton.icon(
                    onPressed: _busy ? null : _submit,
                    icon: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.person_add),
                    label: Text(
                      _busy
                          ? _tr(
                              'Creating Account...',
                              'অ্যাকাউন্ট তৈরি হচ্ছে...',
                            )
                          : _tr(
                              'Create Doctor Account',
                              'চিকিৎসকের অ্যাকাউন্ট তৈরি করুন',
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
