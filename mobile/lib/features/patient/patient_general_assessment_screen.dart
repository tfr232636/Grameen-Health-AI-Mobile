import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'patient_service.dart';

class PatientGeneralAssessmentScreen extends StatefulWidget {
  const PatientGeneralAssessmentScreen({
    super.key,
    required this.patientId,
    required this.service,
  });

  final int patientId;
  final PatientService service;

  @override
  State<PatientGeneralAssessmentScreen> createState() =>
      _PatientGeneralAssessmentScreenState();
}

class _PatientGeneralAssessmentScreenState
    extends State<PatientGeneralAssessmentScreen> {
  static const _green = Color(0xFF15803D);

  final _formKey = GlobalKey<FormState>();

  final _description = TextEditingController();
  final _duration = TextEditingController();
  final _temperature = TextEditingController();
  final _comorbidity = TextEditingController();

  static const _symptoms = <String, List<String>>{
    'fever': ['Fever', 'জ্বর'],
    'cough': ['Cough', 'কাশি'],
    'breathing_problem': ['Breathing difficulty', 'শ্বাসকষ্ট'],
    'chest_pain': ['Chest pain', 'বুকে ব্যথা'],
    'diarrhea': ['Diarrhea', 'ডায়রিয়া'],
    'vomiting': ['Vomiting', 'বমি'],
    'headache': ['Headache', 'মাথাব্যথা'],
    'weakness': ['Weakness', 'দুর্বলতা'],
  };

  final Map<String, String?> _answers = {};

  bool _submitting = false;
  bool _uncertain = false;

  String? _error;

  Map<String, dynamic>? _result;

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  bool get _redFlag =>
      _answers['chest_pain'] == 'yes' || _answers['breathing_problem'] == 'yes';

  @override
  void dispose() {
    _description.dispose();
    _duration.dispose();
    _temperature.dispose();
    _comorbidity.dispose();
    super.dispose();
  }

  // ===================================================
  // SUBMIT TO DJANGO API
  // ===================================================

  Future<void> _submit() async {
    if (_submitting || _uncertain || _result != null) {
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_symptoms.keys.any((key) => _answers[key] == null)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final temperatureText = _temperature.text.trim();

    final fields = <String, dynamic>{
      'symptoms_text': _description.text.trim(),
      for (final key in _symptoms.keys) key: _answers[key]!,
      'duration_days': int.parse(_duration.text.trim()),
      'temperature': temperatureText.isEmpty
          ? null
          : double.parse(temperatureText),
      'comorbidity': _comorbidity.text.trim(),
    };

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await widget.service.submitGeneralAssessment(
        patientId: widget.patientId,
        fields: fields,
      );

      if (!mounted) return;

      setState(() {
        _result = result;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      final status = e.response?.statusCode;

      setState(() {
        if (status == 400) {
          _error = _tr(
            'Invalid assessment information. Check all fields.',
            'মূল্যায়নের তথ্য সঠিক নয়। সব তথ্য পরীক্ষা করুন।',
          );
        } else if (status == 401 || status == 403) {
          _uncertain = true;
          _error = _tr(
            'Access denied or session expired. Log in again.',
            'অনুমতি নেই অথবা সেশনের মেয়াদ শেষ। আবার লগইন করুন।',
          );
        } else {
          _uncertain = true;
          _error = _tr(
            'Submission could not be confirmed. Return to '
                'the dashboard and check the latest result '
                'before submitting again.',
            'মূল্যায়ন সংরক্ষণ নিশ্চিত করা যায়নি। ড্যাশবোর্ডে '
                'ফিরে সর্বশেষ ফলাফল পরীক্ষা করুন।',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _uncertain = true;
        _error = _tr(
          'Unable to confirm the assessment. '
              'Check the dashboard before retrying.',
          'মূল্যায়ন নিশ্চিত করা যায়নি। আবার চেষ্টা করার '
              'আগে ড্যাশবোর্ড পরীক্ষা করুন।',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  // ===================================================
  // RESEARCH PROTOTYPE SAFETY NOTICE
  // ===================================================

  Widget _notice({bool urgent = false}) {
    return Card(
      color: urgent ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              urgent
                  ? _tr('Urgent medical attention', 'জরুরি চিকিৎসাসেবা')
                  : _tr('Research Prototype', 'গবেষণামূলক অ্যাপ'),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: urgent ? Colors.red.shade900 : _green,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              urgent
                  ? _tr(
                      'If these symptoms are real, seek urgent '
                          'medical help. Do not wait for an app result '
                          'or a referral notification.',
                      'উপসর্গগুলো বাস্তব হলে জরুরি চিকিৎসাসেবা নিন। '
                          'অ্যাপের ফলাফল বা রেফারেল নোটিফিকেশনের '
                          'জন্য অপেক্ষা করবেন না।',
                    )
                  : _tr(
                      'Synthetic test data only. This unvalidated '
                          'rule-based assessment is not a diagnosis '
                          'or a substitute for medical care.',
                      'শুধু পরীক্ষামূলক তথ্য ব্যবহার করুন। '
                          'এই যাচাইবিহীন নিয়মভিত্তিক মূল্যায়ন রোগ নির্ণয় '
                          'বা চিকিৎসাসেবার বিকল্প নয়।',
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: _green,
        ),
      ),
    );
  }

  Widget _symptomField(String key, List<String> labels) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        initialValue: _answers[key],
        decoration: InputDecoration(
          labelText: _tr(labels[0], labels[1]),
          border: const OutlineInputBorder(),
        ),
        items: [
          DropdownMenuItem(value: 'yes', child: Text(_tr('Yes', 'হ্যাঁ'))),
          DropdownMenuItem(value: 'no', child: Text(_tr('No', 'না'))),
        ],
        validator: (value) => value == null
            ? _tr('Select Yes or No.', 'হ্যাঁ অথবা না নির্বাচন করুন।')
            : null,
        onChanged: _submitting
            ? null
            : (value) {
                setState(() => _answers[key] = value);
              },
      ),
    );
  }

  // ===================================================
  // ASSESSMENT FORM
  // ===================================================

  Widget _form() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _notice(),

            _section(_tr('Describe Symptoms', 'উপসর্গের বিবরণ')),

            TextFormField(
              controller: _description,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: _tr(
                  'Additional symptoms (optional)',
                  'অতিরিক্ত উপসর্গ (ঐচ্ছিক)',
                ),
                border: const OutlineInputBorder(),
              ),
            ),

            _section(_tr('Symptom Checklist', 'উপসর্গের তালিকা')),

            for (final entry in _symptoms.entries)
              _symptomField(entry.key, entry.value),

            if (_redFlag) _notice(urgent: true),

            _section(
              _tr('Additional Health Information', 'অতিরিক্ত স্বাস্থ্য তথ্য'),
            ),

            TextFormField(
              controller: _duration,
              enabled: !_submitting,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: _tr('Duration in days *', 'উপসর্গের সময়কাল (দিন) *'),
                border: const OutlineInputBorder(),
                counterText: '',
              ),
              validator: (value) {
                final days = int.tryParse(value?.trim() ?? '');

                if (days == null || days < 0 || days > 9999) {
                  return _tr(
                    'Enter a valid non-negative number of days.',
                    'সঠিক দিনসংখ্যা লিখুন।',
                  );
                }

                return null;
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _temperature,
              enabled: !_submitting,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _tr(
                  'Temperature (°F) - optional',
                  'তাপমাত্রা (°F) - ঐচ্ছিক',
                ),
                helperText: _tr(
                  'Leave blank if not measured.',
                  'মাপা না হলে খালি রাখুন।',
                ),
                helperMaxLines: 2,
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                final raw = value?.trim() ?? '';

                if (raw.isEmpty) return null;

                final number = double.tryParse(raw);

                if (number == null || !number.isFinite) {
                  return _tr(
                    'Enter a finite numeric temperature.',
                    'সঠিক সংখ্যামূলক তাপমাত্রা লিখুন।',
                  );
                }

                return null;
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _comorbidity,
              enabled: !_submitting,
              maxLength: 150,
              decoration: InputDecoration(
                labelText: _tr(
                  'Existing conditions (optional)',
                  'পূর্ববর্তী রোগ (ঐচ্ছিক)',
                ),
                border: const OutlineInputBorder(),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Colors.red.shade800)),
            ],

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _submitting || _uncertain ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(52),
              ),
              icon: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.monitor_heart_outlined),
              label: Text(
                _submitting
                    ? _tr('Submitting...', 'জমা হচ্ছে...')
                    : _tr(
                        'Submit Test Assessment',
                        'পরীক্ষামূলক মূল্যায়ন জমা দিন',
                      ),
              ),
            ),

            if (_uncertain)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_tr('Return to Dashboard', 'ড্যাশবোর্ডে ফিরে যান')),
              ),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // ACTUAL API RESULT
  // ===================================================

  Color _riskColor(String level) {
    switch (level) {
      case 'Emergency':
      case 'High Risk':
        return Colors.red.shade800;
      case 'Moderate Risk':
        return Colors.orange.shade800;
      case 'Low Risk':
        return _green;
      default:
        return Colors.blueGrey;
    }
  }

  String _riskLabel(String level) {
    switch (level) {
      case 'Emergency':
        return _tr(level, 'জরুরি অবস্থা');
      case 'High Risk':
        return _tr(level, 'উচ্চ ঝুঁকি');
      case 'Moderate Risk':
        return _tr(level, 'মাঝারি ঝুঁকি');
      case 'Low Risk':
        return _tr(level, 'কম ঝুঁকি');
      default:
        return level;
    }
  }

  Widget _resultView(Map<String, dynamic> data) {
    final level = data['risk_level'] as String;
    final color = _riskColor(level);

    final emergency =
        level == 'Emergency' || data['emergency_override'] == true;

    final reasons = (data['main_reasons'] as List?) ?? [];

    final referral = data['referral'];

    final alerts = (data['alerts_created'] as List?) ?? [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _notice(),

        if (emergency || _redFlag) _notice(urgent: true),

        _section(
          _tr('Recorded Assessment Result', 'সংরক্ষিত মূল্যায়নের ফলাফল'),
        ),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.monitor_heart_outlined, color: color, size: 48),
                const SizedBox(height: 12),
                Text(
                  _riskLabel(level),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${data['risk_score']}',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  _tr(
                    'Rule-based score (not a percentage)',
                    'নিয়মভিত্তিক স্কোর (শতাংশ নয়)',
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),

        _section(_tr('Recorded Risk Factors', 'ঝুঁকির কারণসমূহ')),

        Card(
          child: Column(
            children: [
              if (reasons.isEmpty)
                ListTile(
                  title: Text(
                    _tr(
                      'No factors scored by this engine.',
                      'এই ইঞ্জিন কোনো কারণের স্কোর নির্ধারণ করেনি।',
                    ),
                  ),
                ),
              for (final reason in reasons)
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(reason.toString()),
                ),
            ],
          ),
        ),

        _section(_tr('Unvalidated Engine Output', 'যাচাইবিহীন ইঞ্জিনের ফলাফল')),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(data['recommendation']?.toString() ?? '-'),
          ),
        ),

        _section(_tr('Referral & Alerts', 'রেফারেল ও অ্যালার্ট')),

        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.medical_services_outlined,
                  color: _green,
                ),
                title: Text(
                  referral is Map
                      ? '${referral['type']}'
                      : _tr('No referral created', 'কোনো রেফারেল তৈরি হয়নি'),
                ),
                subtitle: referral is Map
                    ? Text('${referral['status']}')
                    : null,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.notifications_outlined,
                  color: _green,
                ),
                title: Text(
                  '${_tr('Alert records created', 'তৈরি অ্যালার্ট রেকর্ড')}: '
                  '${alerts.length}',
                ),
                subtitle: Text(
                  _tr(
                    'Delivery and medical response are not confirmed.',
                    'অ্যালার্ট পৌঁছানো বা চিকিৎসাসেবা নিশ্চিত নয়।',
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.home_outlined),
          label: Text(_tr('Back to Dashboard', 'ড্যাশবোর্ডে ফিরে যান')),
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAF9),
        appBar: AppBar(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          title: Text(
            _result == null
                ? _tr('General Assessment', 'সাধারণ স্বাস্থ্য মূল্যায়ন')
                : _tr('Assessment Result', 'মূল্যায়নের ফলাফল'),
          ),
        ),
        body: _result == null ? _form() : _resultView(_result!),
      ),
    );
  }
}
