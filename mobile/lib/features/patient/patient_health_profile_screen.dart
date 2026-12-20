import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'patient_service.dart';

class PatientHealthProfileScreen extends StatefulWidget {
  const PatientHealthProfileScreen({super.key, this.service});

  final PatientService? service;

  @override
  State<PatientHealthProfileScreen> createState() =>
      _PatientHealthProfileScreenState();
}

class _PatientHealthProfileScreenState
    extends State<PatientHealthProfileScreen> {
  static const _green = Color(0xFF15803D);

  late final PatientService _service;

  final _formKey = GlobalKey<FormState>();

  final _fields = {
    for (final key in const [
      'name',
      'age',
      'phone',
      'village',
      'union_name',
      'upazila',
      'district',
      'emergency_contact',
    ])
      key: TextEditingController(),
  };

  PatientProfile? _profile;

  String? _gender;
  String? _pregnancy;

  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;
  bool _needsReload = false;

  String? _error;

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? PatientService();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // ===================================================
  // LOAD EXISTING PROFILE
  // ===================================================

  void _fill(PatientProfile? profile) {
    _fields['name']!.text = profile?.name ?? '';
    _fields['age']!.text = profile?.age.toString() ?? '';
    _fields['phone']!.text = profile?.phone ?? '';
    _fields['village']!.text = profile?.village ?? '';
    _fields['union_name']!.text = profile?.unionName ?? '';
    _fields['upazila']!.text = profile?.upazila ?? '';
    _fields['district']!.text = profile?.district ?? '';
    _fields['emergency_contact']!.text = profile?.emergencyContact ?? '';

    _gender = profile?.gender;
    _pregnancy = profile?.pregnancyStatus;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
      _error = null;
    });

    try {
      final profile = await _service.getMyProfile();

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _fill(profile);
        _needsReload = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadFailed = true;
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String? _optional(String key) {
    final value = _fields[key]!.text.trim();
    return value.isEmpty ? null : value;
  }

  // ===================================================
  // CREATE OR UPDATE PROFILE
  // ===================================================

  Future<void> _save() async {
    if (_saving || _needsReload) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final payload = <String, dynamic>{
      'name': _fields['name']!.text.trim(),
      'age': int.parse(_fields['age']!.text.trim()),
      'gender': _gender!,
      'pregnancy_status': _gender == 'female' ? _pregnancy! : 'no',
      'phone': _optional('phone'),
      'village': _optional('village'),
      'union_name': _optional('union_name'),
      'upazila': _optional('upazila'),
      'district': _optional('district'),
      'emergency_contact': _optional('emergency_contact'),
    };

    final creating = _profile == null;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final saved = creating
          ? await _service.createProfile(payload)
          : await _service.updateProfile(payload);

      if (!mounted) return;

      setState(() {
        _profile = saved;
        _fill(saved);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _green,
          content: Text(
            creating
                ? _tr(
                    'Health profile created successfully.',
                    'স্বাস্থ্য প্রোফাইল সফলভাবে তৈরি হয়েছে।',
                  )
                : _tr(
                    'Health profile updated successfully.',
                    'স্বাস্থ্য প্রোফাইল সফলভাবে আপডেট হয়েছে।',
                  ),
          ),
        ),
      );
      setState(() => _saving = false);

      await WidgetsBinding.instance.endOfFrame;

      if (!mounted) return;

      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } on DioException catch (e) {
      if (!mounted) return;

      final status = e.response?.statusCode;

      setState(() {
        if (status == 401) {
          _error = _tr(
            'Session expired. Please log in again.',
            'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।',
          );
        } else if (status == 403) {
          _error = _tr(
            'Patient permission required.',
            'রোগীর অ্যাকাউন্টের অনুমতি প্রয়োজন।',
          );
        } else if (status == 400) {
          _error = _tr(
            'Profile request rejected. Check your information. '
                'If a profile already exists, reload it.',
            'অনুরোধ গ্রহণ করা হয়নি। তথ্য পরীক্ষা করুন। '
                'প্রোফাইল আগে থেকে থাকলে পুনরায় লোড করুন।',
          );
        } else {
          _needsReload = true;

          _error = _tr(
            'Save could not be confirmed. Reload the profile '
                'before trying again.',
            'তথ্য সংরক্ষণ নিশ্চিত করা যায়নি। আবার চেষ্টা করার '
                'আগে প্রোফাইল পুনরায় লোড করুন।',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _needsReload = true;

        _error = _tr(
          'Unable to confirm the saved profile. Please reload.',
          'প্রোফাইল সংরক্ষণ নিশ্চিত করা যায়নি। পুনরায় লোড করুন।',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ===================================================
  // FORM FIELD
  // ===================================================

  Widget _field(
    String key,
    String label, {
    bool requiredField = false,
    bool isAge = false,
    bool isPhone = false,
    int maxLength = 100,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _fields[key],
        enabled: !_saving,
        maxLength: maxLength,
        keyboardType: isAge
            ? TextInputType.number
            : isPhone
            ? TextInputType.phone
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: requiredField ? '$label *' : label,
          border: const OutlineInputBorder(),
          counterText: '',
        ),
        validator: (value) {
          final text = value?.trim() ?? '';

          if (requiredField && text.isEmpty) {
            return _tr('This field is required.', 'এই তথ্যটি আবশ্যক।');
          }

          if (isAge) {
            final age = int.tryParse(text);

            if (age == null || age <= 0) {
              return _tr(
                'Enter a valid age greater than zero.',
                'শূন্যের চেয়ে বেশি সঠিক বয়স লিখুন।',
              );
            }
          }

          return null;
        },
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 14),
      child: Text(
        title,
        style: const TextStyle(
          color: _green,
          fontSize: 19,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ===================================================
  // HEALTH PROFILE FORM
  // ===================================================

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: const Color(0xFFDCFCE7),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Icon(Icons.person_outline, color: _green, size: 46),
                  const SizedBox(height: 10),
                  Text(
                    _profile == null
                        ? _tr(
                            'Create Health Profile',
                            'স্বাস্থ্য প্রোফাইল তৈরি করুন',
                          )
                        : _tr(
                            'Edit Health Profile',
                            'স্বাস্থ্য প্রোফাইল সম্পাদনা করুন',
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _green,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _tr(
                      'Enter accurate information for your '
                          'health records.',
                      'আপনার স্বাস্থ্য রেকর্ডের জন্য সঠিক '
                          'তথ্য প্রদান করুন।',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          _section(_tr('Personal Information', 'ব্যক্তিগত তথ্য')),

          _field('name', _tr('Full Name', 'পূর্ণ নাম'), requiredField: true),

          _field(
            'age',
            _tr('Age in Years', 'বয়স (বছর)'),
            requiredField: true,
            isAge: true,
            maxLength: 3,
          ),

          DropdownButtonFormField<String>(
            initialValue: _gender,
            decoration: InputDecoration(
              labelText: _tr('Gender *', 'লিঙ্গ *'),
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(
                value: 'male',
                child: Text(_tr('Male', 'পুরুষ')),
              ),
              DropdownMenuItem(
                value: 'female',
                child: Text(_tr('Female', 'নারী')),
              ),
              DropdownMenuItem(
                value: 'other',
                child: Text(_tr('Other', 'অন্যান্য')),
              ),
            ],
            validator: (value) => value == null
                ? _tr('Select gender.', 'লিঙ্গ নির্বাচন করুন।')
                : null,
            onChanged: _saving
                ? null
                : (value) {
                    setState(() {
                      _gender = value;
                      _pregnancy = value == 'female' ? null : 'no';
                    });
                  },
          ),

          const SizedBox(height: 14),

          if (_gender == 'female') ...[
            DropdownButtonFormField<String>(
              initialValue: _pregnancy,
              decoration: InputDecoration(
                labelText: _tr('Pregnancy Status *', 'গর্ভাবস্থার অবস্থা *'),
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: 'yes',
                  child: Text(_tr('Yes', 'হ্যাঁ')),
                ),
                DropdownMenuItem(value: 'no', child: Text(_tr('No', 'না'))),
              ],
              validator: (value) => value == null
                  ? _tr(
                      'Select pregnancy status.',
                      'গর্ভাবস্থার অবস্থা নির্বাচন করুন।',
                    )
                  : null,
              onChanged: _saving
                  ? null
                  : (value) {
                      setState(() => _pregnancy = value);
                    },
            ),

            const SizedBox(height: 14),
          ],

          _field(
            'phone',
            _tr('Phone Number', 'ফোন নম্বর'),
            isPhone: true,
            maxLength: 30,
          ),

          _section(_tr('Address', 'ঠিকানা')),

          _field('village', _tr('Village', 'গ্রাম')),

          _field('union_name', _tr('Union', 'ইউনিয়ন')),

          _field('upazila', _tr('Upazila', 'উপজেলা')),

          _field('district', _tr('District', 'জেলা')),

          _section(_tr('Emergency Contact', 'জরুরি যোগাযোগ')),

          _field(
            'emergency_contact',
            _tr('Emergency Phone', 'জরুরি ফোন নম্বর'),
            isPhone: true,
            maxLength: 30,
          ),

          if (_profile != null)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.volunteer_activism_outlined,
                  color: _green,
                ),
                title: Text(_tr('Assigned CHW', 'নির্ধারিত স্বাস্থ্যকর্মী')),
                subtitle: Text(
                  _profile!.assignedChwName ??
                      _tr('Not assigned yet', 'এখনো নির্ধারণ করা হয়নি'),
                ),
              ),
            ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            TextButton.icon(
              onPressed: _saving ? null : _load,
              icon: const Icon(Icons.refresh),
              label: Text(
                _tr(
                  'Reload profile (discard unsaved changes)',
                  'পুনরায় লোড করুন (অসংরক্ষিত তথ্য বাদ যাবে)',
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),

          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _green),
              onPressed: _saving || _needsReload ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _saving
                    ? _tr('Saving...', 'সংরক্ষণ হচ্ছে...')
                    : _tr(
                        'Save Health Profile',
                        'স্বাস্থ্য প্রোফাইল সংরক্ষণ করুন',
                      ),
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAF9),
        appBar: AppBar(
          title: Text(_tr('Health Profile', 'স্বাস্থ্য প্রোফাইল')),
          foregroundColor: Colors.white,
          backgroundColor: _green,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadFailed
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _tr(
                          'Unable to load health profile.',
                          'স্বাস্থ্য প্রোফাইল লোড করা যায়নি।',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: Text(_tr('Try Again', 'আবার চেষ্টা করুন')),
                      ),
                    ],
                  ),
                ),
              )
            : _buildForm(),
      ),
    );
  }
}
