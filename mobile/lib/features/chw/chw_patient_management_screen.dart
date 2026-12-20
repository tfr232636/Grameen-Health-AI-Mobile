import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../patient/patient_service.dart';
import '../patient/patient_general_assessment_screen.dart';
import '../patient/patient_maternal_assessment_screen.dart';
import '../patient/patient_live_history_screen.dart';

import 'chw_service.dart';

class ChwPatientFormScreen extends StatefulWidget {
  const ChwPatientFormScreen({super.key, required this.service, this.patient});

  final ChwService service;
  final Map<String, dynamic>? patient;

  @override
  State<ChwPatientFormScreen> createState() => _ChwPatientFormScreenState();
}

class _ChwPatientFormScreenState extends State<ChwPatientFormScreen> {
  static const _green = Color(0xFF15803D);

  final _formKey = GlobalKey<FormState>();

  final _controllers = {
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

  String? _gender;
  String? _pregnancy;

  bool _saving = false;
  bool _uncertain = false;

  String? _error;

  bool get _editing => widget.patient != null;

  String _tr(String en, String bn) =>
      Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

  @override
  void initState() {
    super.initState();

    final patient = widget.patient;

    if (patient != null) {
      for (final entry in _controllers.entries) {
        entry.value.text = patient[entry.key]?.toString() ?? '';
      }

      _gender = patient['gender'] as String?;
      _pregnancy = patient['pregnancy_status'] as String?;
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  Widget _field(
    String key,
    String label, {
    bool requiredField = false,
    bool numeric = false,
    bool phone = false,
    int maxLength = 100,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _controllers[key],
        enabled: !_saving && !_uncertain,
        maxLength: maxLength,
        keyboardType: numeric
            ? TextInputType.number
            : phone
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
            return _tr('Required field', 'তথ্য আবশ্যক');
          }

          if (numeric) {
            final age = int.tryParse(text);

            if (age == null || age <= 0 || age > 120) {
              return _tr('Enter a valid age.', 'সঠিক বয়স লিখুন।');
            }
          }

          return null;
        },
      ),
    );
  }

  Future<void> _save() async {
    if (_saving || _uncertain) return;

    if (!_formKey.currentState!.validate()) return;

    final payload = <String, dynamic>{
      for (final entry in _controllers.entries)
        if (entry.key != 'age') entry.key: entry.value.text.trim(),
      'age': int.parse(_controllers['age']!.text.trim()),
      'gender': _gender,
      'pregnancy_status': _gender == 'female' ? _pregnancy : 'no',
    };

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_editing) {
        await widget.service.updatePatient(
          widget.patient!['id'] as int,
          payload,
        );
      } else {
        await widget.service.createPatient(payload);
      }

      if (!mounted) return;

      setState(() => _saving = false);

      await WidgetsBinding.instance.endOfFrame;

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        final status = e.response?.statusCode;

        _uncertain = status != 400;

        _error = status == 400
            ? _tr(
                'Invalid information. Check the fields.',
                'তথ্য সঠিক নয়। ফর্ম পরীক্ষা করুন।',
              )
            : _tr(
                'Save could not be confirmed. Return and '
                    'refresh the patient list before retrying.',
                'সংরক্ষণ নিশ্চিত করা যায়নি। ফিরে গিয়ে '
                    'রোগীর তালিকা রিফ্রেশ করুন।',
              );
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _uncertain = true;
        _error = _tr(
          'Unable to confirm save. Check the patient list.',
          'সংরক্ষণ নিশ্চিত করা যায়নি। রোগীর তালিকা দেখুন।',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          title: Text(
            _editing
                ? _tr('Edit Patient', 'রোগীর তথ্য সম্পাদনা')
                : _tr('Register Patient', 'রোগী নিবন্ধন'),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: const Color(0xFFDCFCE7),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _tr(
                      'Research prototype. Register synthetic '
                          'patient records only. This does not '
                          'create a patient login account.',
                      'গবেষণামূলক অ্যাপ। শুধু পরীক্ষামূলক '
                          'রোগীর রেকর্ড তৈরি করুন। এটি রোগীর '
                          'লগইন অ্যাকাউন্ট তৈরি করে না।',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _field(
                'name',
                _tr('Full name', 'পূর্ণ নাম'),
                requiredField: true,
              ),

              _field(
                'age',
                _tr('Age in years', 'বয়স (বছর)'),
                requiredField: true,
                numeric: true,
                maxLength: 3,
              ),

              DropdownButtonFormField<String>(
                initialValue: _gender,
                decoration: InputDecoration(
                  labelText: _tr('Gender *', 'লিঙ্গ *'),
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
                    ? _tr('Select gender', 'লিঙ্গ নির্বাচন করুন')
                    : null,
                onChanged: _saving || _uncertain
                    ? null
                    : (value) {
                        setState(() {
                          _gender = value;
                          _pregnancy = null;
                        });
                      },
              ),

              if (_gender == 'female') ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _pregnancy,
                  decoration: InputDecoration(
                    labelText: _tr(
                      'Pregnancy status *',
                      'গর্ভাবস্থার অবস্থা *',
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'yes',
                      child: Text(_tr('Yes', 'হ্যাঁ')),
                    ),
                    DropdownMenuItem(value: 'no', child: Text(_tr('No', 'না'))),
                  ],
                  validator: (value) => value == null
                      ? _tr('Select Yes or No', 'হ্যাঁ বা না নির্বাচন করুন')
                      : null,
                  onChanged: _saving || _uncertain
                      ? null
                      : (value) {
                          setState(() => _pregnancy = value);
                        },
                ),
              ],

              const SizedBox(height: 14),

              _field(
                'phone',
                _tr('Phone number', 'ফোন নম্বর'),
                phone: true,
                maxLength: 30,
              ),

              _field('village', _tr('Village', 'গ্রাম')),
              _field('union_name', _tr('Union', 'ইউনিয়ন')),
              _field('upazila', _tr('Upazila', 'উপজেলা')),
              _field('district', _tr('District', 'জেলা')),

              _field(
                'emergency_contact',
                _tr('Emergency contact', 'জরুরি যোগাযোগ'),
                phone: true,
                maxLength: 30,
              ),

              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.red.shade800),
                  ),
                ),

              FilledButton.icon(
                onPressed: _saving || _uncertain ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  _saving
                      ? _tr('Saving...', 'সংরক্ষণ হচ্ছে...')
                      : _tr('Save Patient', 'রোগীর তথ্য সংরক্ষণ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// CHW PATIENT DETAILS
// =====================================================

class ChwPatientDetailScreen extends StatefulWidget {
  const ChwPatientDetailScreen({
    super.key,
    required this.patientId,
    required this.service,
  });

  final int patientId;
  final ChwService service;

  @override
  State<ChwPatientDetailScreen> createState() => _ChwPatientDetailScreenState();
}

class _ChwPatientDetailScreenState extends State<ChwPatientDetailScreen> {
  static const _green = Color(0xFF15803D);

  final _patientService = PatientService();

  late Future<Map<String, dynamic>> _future;

  String _tr(String en, String bn) =>
      Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

  @override
  void initState() {
    super.initState();
    _future = widget.service.getPatient(widget.patientId);
  }

  void _reload() {
    setState(() {
      _future = widget.service.getPatient(widget.patientId);
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));

    if (!mounted) return;

    _reload();
  }

  Future<void> _edit(Map<String, dynamic> patient) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            ChwPatientFormScreen(service: widget.service, patient: patient),
      ),
    );

    if (!mounted) return;

    _reload();

    if (saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr('Patient information saved.', 'রোগীর তথ্য সংরক্ষিত হয়েছে।'),
          ),
        ),
      );
    }
  }

  Future<void> _assessment(
    Map<String, dynamic> patient, {
    required bool maternal,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_tr('Confirm patient', 'রোগী নিশ্চিত করুন')),
        content: Text(
          '${patient['name']}\n'
          '${_tr('Patient ID', 'রোগীর আইডি')}: '
          '${widget.patientId}\n\n'
          '${_tr('Submit synthetic assessment data for this patient only.', 'শুধু এই রোগীর পরীক্ষামূলক মূল্যায়ন জমা দিন।')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(_tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(_tr('Continue', 'এগিয়ে যান')),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await _open(
      maternal
          ? PatientMaternalAssessmentScreen(
              patientId: widget.patientId,
              service: _patientService,
            )
          : PatientGeneralAssessmentScreen(
              patientId: widget.patientId,
              service: _patientService,
            ),
    );
  }

  Widget _details(Map<String, dynamic> patient) {
    final pregnant = patient['pregnancy_status'] == 'yes';

    final address =
        [
              patient['village'],
              patient['union_name'],
              patient['upazila'],
              patient['district'],
            ]
            .where(
              (value) => value != null && value.toString().trim().isNotEmpty,
            )
            .join(', ');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFDCFCE7),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.account_circle_outlined,
                  size: 48,
                  color: _green,
                ),
                const SizedBox(height: 12),
                Text(
                  patient['name'].toString(),
                  style: const TextStyle(
                    color: _green,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_tr('Patient ID', 'রোগীর আইডি')}: '
                  '${patient['id']}',
                ),
                Text('${_tr('Age', 'বয়স')}: ${patient['age']}'),
                if (address.isNotEmpty) Text(address),
                if (pregnant)
                  Text(
                    _tr('Maternal health profile', 'মাতৃস্বাস্থ্য প্রোফাইল'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _green,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: () => _edit(patient),
          icon: const Icon(Icons.edit_outlined),
          label: Text(_tr('Edit Patient Profile', 'রোগীর প্রোফাইল সম্পাদনা')),
        ),

        const SizedBox(height: 12),

        FilledButton.icon(
          onPressed: () => _open(
            Scaffold(
              appBar: AppBar(
                title: Text(_tr('Patient History', 'রোগীর ইতিহাস')),
              ),
              body: PatientLiveHistoryScreen(patientId: widget.patientId),
            ),
          ),
          icon: const Icon(Icons.history),
          label: Text(_tr('Medical History', 'চিকিৎসার ইতিহাস')),
        ),

        const SizedBox(height: 12),

        FilledButton.icon(
          onPressed: () => _assessment(patient, maternal: false),
          icon: const Icon(Icons.monitor_heart_outlined),
          label: Text(
            _tr('General Health Assessment', 'সাধারণ স্বাস্থ্য মূল্যায়ন'),
          ),
        ),

        if (pregnant) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _assessment(patient, maternal: true),
            icon: const Icon(Icons.favorite_outline),
            label: Text(
              _tr('Maternal Health Assessment', 'মাতৃস্বাস্থ্য মূল্যায়ন'),
            ),
          ),
        ],

        const SizedBox(height: 20),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _tr(
                'Synthetic records only. Risk assessments '
                    'are unvalidated and do not replace medical care.',
                'শুধু পরীক্ষামূলক রেকর্ড। যাচাইবিহীন ঝুঁকি '
                    'মূল্যায়ন চিকিৎসাসেবার বিকল্প নয়।',
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: Text(_tr('Patient Details', 'রোগীর বিস্তারিত তথ্য')),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _tr(
                        'Unable to load authorized patient information.',
                        'অনুমোদিত রোগীর তথ্য লোড করা যায়নি।',
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reload,
                      child: Text(_tr('Try Again', 'আবার চেষ্টা করুন')),
                    ),
                  ],
                ),
              ),
            );
          }

          return _details(snapshot.data!);
        },
      ),
    );
  }
}
