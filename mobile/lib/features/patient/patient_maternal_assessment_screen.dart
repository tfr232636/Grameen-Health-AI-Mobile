import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'patient_service.dart';

class PatientMaternalAssessmentScreen extends StatefulWidget {
  const PatientMaternalAssessmentScreen({
    super.key,
    required this.patientId,
    required this.service,
  });

  final int patientId;
  final PatientService service;

  @override
  State<PatientMaternalAssessmentScreen> createState() =>
      _PatientMaternalAssessmentScreenState();
}

class _PatientMaternalAssessmentScreenState
    extends State<PatientMaternalAssessmentScreen> {
  static const _green = Color(0xFF15803D);

  final _formKey = GlobalKey<FormState>();

  final _controllers = {
    for (final key in const [
      'pregnancy_week',
      'systolic_bp',
      'diastolic_bp',
      'hemoglobin',
      'blood_sugar',
      'body_temperature',
      'heart_rate',
      'anc_visit_count',
    ])
      key: TextEditingController(),
  };

  static const _dangerSigns = <String, List<String>>{
    'bleeding': ['Bleeding during pregnancy', 'গর্ভাবস্থায় রক্তপাত'],
    'swelling': ['Swelling', 'শরীর ফুলে যাওয়া'],
    'severe_headache': ['Severe headache', 'তীব্র মাথাব্যথা'],
    'reduced_fetal_movement': [
      'Reduced fetal movement',
      'গর্ভস্থ শিশুর নড়াচড়া কমে যাওয়া',
    ],
  };

  static const _history = <String, List<String>>{
    'previous_miscarriage': ['Previous miscarriage', 'পূর্ববর্তী গর্ভপাত'],
    'previous_c_section': ['Previous C-section', 'পূর্ববর্তী সিজারিয়ান প্রসব'],
    'previous_complication': [
      'Previous pregnancy complication',
      'পূর্ববর্তী গর্ভকালীন জটিলতা',
    ],
  };

  final Map<String, String?> _answers = {};

  bool _submitting = false;
  bool _uncertain = false;

  String? _error;
  Map<String, dynamic>? _result;

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  bool get _hasDangerSign =>
      _dangerSigns.keys.any((key) => _answers[key] == 'yes');

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // ===================================================
  // SUBMIT MATERNAL ASSESSMENT
  // ===================================================

  num? _optionalNumber(String key, {bool decimal = true}) {
    final text = _controllers[key]!.text.trim();

    if (text.isEmpty) return null;

    return decimal ? double.parse(text) : int.parse(text);
  }

  Future<void> _submit() async {
    if (_submitting || _uncertain || _result != null) {
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final requiredAnswers = [..._dangerSigns.keys, ..._history.keys];

    if (requiredAnswers.any((key) => _answers[key] == null)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final payload = <String, dynamic>{
      'pregnancy_week': int.parse(_controllers['pregnancy_week']!.text.trim()),
      'systolic_bp': int.parse(_controllers['systolic_bp']!.text.trim()),
      'diastolic_bp': int.parse(_controllers['diastolic_bp']!.text.trim()),
      'hemoglobin': double.parse(_controllers['hemoglobin']!.text.trim()),
      'anc_visit_count': int.parse(
        _controllers['anc_visit_count']!.text.trim(),
      ),
      'measurement_units': {
        'age': 'years',
        'systolic_bp': 'mmHg',
        'diastolic_bp': 'mmHg',
        'blood_sugar': 'mmol/L',
        'body_temperature': 'Celsius',
        'heart_rate': 'bpm',
      },
      'blood_sugar': _optionalNumber('blood_sugar'),
      'body_temperature': _optionalNumber('body_temperature'),
      'heart_rate': _optionalNumber('heart_rate', decimal: false),
      for (final key in requiredAnswers) key: _answers[key]!,
    };

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await widget.service.submitMaternalAssessment(
        patientId: widget.patientId,
        fields: payload,
      );

      if (!mounted) return;

      setState(() => _result = result);
    } on DioException catch (e) {
      if (!mounted) return;

      final status = e.response?.statusCode;

      setState(() {
        if (status == 400) {
          _error = _tr(
            'Assessment rejected. Check the measurements '
                'and pregnancy profile.',
            'মূল্যায়ন গ্রহণ করা হয়নি। পরিমাপ ও গর্ভাবস্থার '
                'প্রোফাইল পরীক্ষা করুন।',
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
            'Submission could not be confirmed. Check the '
                'dashboard before submitting again.',
            'মূল্যায়ন নিশ্চিত করা যায়নি। পুনরায় জমা দেওয়ার '
                'আগে ড্যাশবোর্ড পরীক্ষা করুন।',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _uncertain = true;
        _error = _tr(
          'Unable to confirm the saved assessment.',
          'মূল্যায়ন সংরক্ষণ নিশ্চিত করা যায়নি।',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  // ===================================================
  // SAFETY NOTICE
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
                  ? _tr(
                      'Seek urgent medical attention',
                      'জরুরি চিকিৎসাসেবা নিন',
                    )
                  : _tr('Research Prototype', 'গবেষণামূলক অ্যাপ'),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: urgent ? Colors.red.shade900 : _green,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              urgent
                  ? _tr(
                      'If these symptoms or results are real, '
                          'seek urgent medical care. Do not wait '
                          'for an app result or alert.',
                      'এই উপসর্গ বা ফলাফল বাস্তব হলে জরুরি '
                          'চিকিৎসাসেবা নিন। অ্যাপের ফলাফল বা '
                          'অ্যালার্টের জন্য অপেক্ষা করবেন না।',
                    )
                  : _tr(
                      'Synthetic test data only. This '
                          'unvalidated rule-based assessment '
                          'cannot diagnose pregnancy complications '
                          'or replace antenatal care.',
                      'শুধু পরীক্ষামূলক তথ্য ব্যবহার করুন। '
                          'এই যাচাইবিহীন নিয়মভিত্তিক মূল্যায়ন '
                          'গর্ভকালীন জটিলতা নির্ণয় বা মাতৃস্বাস্থ্য '
                          'চিকিৎসার বিকল্প নয়।',
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: _green,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ===================================================
  // NUMERIC MEASUREMENT FIELDS
  // ===================================================

  Widget _numberField(
    String key,
    String label, {
    bool decimal = false,
    bool allowZero = false,
    bool optional = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _controllers[key],
        enabled: !_submitting,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        decoration: InputDecoration(
          labelText: optional
              ? '$label (${_tr('Optional', 'ঐচ্ছিক')})'
              : '$label *',
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';

          if (optional && text.isEmpty) return null;

          final num? number = decimal
              ? double.tryParse(text)
              : int.tryParse(text);

          if (number == null ||
              !number.isFinite ||
              (allowZero ? number < 0 : number <= 0) ||
              (!decimal && number > 2147483647)) {
            return _tr(
              'Enter a valid numeric value.',
              'সঠিক সংখ্যামূলক তথ্য লিখুন।',
            );
          }

          return null;
        },
      ),
    );
  }

  // ===================================================
  // EXPLICIT YES / NO FIELDS
  // ===================================================

  Widget _choiceField(String key, List<String> labels) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        initialValue: _answers[key],
        isExpanded: true,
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
  // MATERNAL FORM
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

            if (_hasDangerSign) _notice(urgent: true),

            _section(_tr('Pregnancy Information', 'গর্ভাবস্থার তথ্য')),

            _numberField(
              'pregnancy_week',
              _tr('Pregnancy week', 'গর্ভাবস্থার সপ্তাহ'),
            ),

            _section(
              _tr('Measured Health Information', 'পরিমাপ করা স্বাস্থ্য তথ্য'),
            ),

            Text(
              _tr(
                'Use measured values only. Do not guess '
                    'blood pressure or hemoglobin.',
                'শুধু পরিমাপ করা তথ্য ব্যবহার করুন। '
                    'রক্তচাপ বা হিমোগ্লোবিন অনুমান করবেন না।',
              ),
            ),

            const SizedBox(height: 14),

            _numberField(
              'systolic_bp',
              _tr('Systolic BP (mmHg)', 'সিস্টোলিক রক্তচাপ (mmHg)'),
            ),

            _numberField(
              'diastolic_bp',
              _tr('Diastolic BP (mmHg)', 'ডায়াস্টোলিক রক্তচাপ (mmHg)'),
            ),

            _numberField(
              'hemoglobin',
              _tr('Hemoglobin (g/dL)', 'হিমোগ্লোবিন (g/dL)'),
              decimal: true,
            ),

            _section(
              _tr(
                'Additional Health Measurements',
                'অতিরিক্ত স্বাস্থ্য পরিমাপ',
              ),
            ),

            Text(
              _tr(
                'Optional research measurements. Enter measured values '
                    'in the specified units only. Leave blank if unavailable.',
                'ঐচ্ছিক গবেষণামূলক পরিমাপ। নির্ধারিত এককে শুধু '
                    'পরিমাপ করা তথ্য দিন। তথ্য না থাকলে খালি রাখুন।',
              ),
            ),

            const SizedBox(height: 14),

            _numberField(
              'blood_sugar',
              _tr('Blood Sugar (mmol/L)', 'রক্তে শর্করা (mmol/L)'),
              decimal: true,
              optional: true,
            ),

            _numberField(
              'body_temperature',
              _tr('Body Temperature (°C)', 'শরীরের তাপমাত্রা (°C)'),
              decimal: true,
              optional: true,
            ),

            _numberField(
              'heart_rate',
              _tr('Heart Rate (bpm)', 'হৃদস্পন্দন (bpm)'),
              optional: true,
            ),

            _section(_tr('Maternal Danger Signs', 'মাতৃস্বাস্থ্যের বিপদসংকেত')),

            for (final entry in _dangerSigns.entries)
              _choiceField(entry.key, entry.value),

            if (_hasDangerSign) _notice(urgent: true),

            _section(
              _tr(
                'Previous Pregnancy History',
                'পূর্ববর্তী গর্ভাবস্থার ইতিহাস',
              ),
            ),

            for (final entry in _history.entries)
              _choiceField(entry.key, entry.value),

            _section(_tr('Antenatal Care', 'গর্ভকালীন স্বাস্থ্যসেবা')),

            _numberField(
              'anc_visit_count',
              _tr('ANC visit count', 'গর্ভকালীন স্বাস্থ্য পরীক্ষার সংখ্যা'),
              allowZero: true,
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade800),
                ),
              ),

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
                  : const Icon(Icons.favorite_outline),
              label: Text(
                _submitting
                    ? _tr('Submitting...', 'জমা হচ্ছে...')
                    : _tr(
                        'Submit Maternal Test',
                        'মাতৃস্বাস্থ্য পরীক্ষামূলক মূল্যায়ন জমা দিন',
                      ),
              ),
            ),

            if (_uncertain)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_tr('Return to Dashboard', 'ড্যাশবোর্ডে ফিরে যান')),
              ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // LIVE MATERNAL RESULT
  // ===================================================

  String _riskLabel(String level) {
    switch (level) {
      case 'Low Risk':
        return _tr(level, 'কম ঝুঁকি');
      case 'Moderate Risk':
        return _tr(level, 'মাঝারি ঝুঁকি');
      case 'High Risk':
        return _tr(level, 'উচ্চ ঝুঁকি');
      case 'Emergency':
        return _tr(level, 'জরুরি অবস্থা');
      default:
        return level;
    }
  }

  Color _riskColor(String level) {
    switch (level) {
      case 'Low Risk':
        return _green;
      case 'Moderate Risk':
        return Colors.orange.shade800;
      case 'High Risk':
      case 'Emergency':
        return Colors.red.shade800;
      default:
        return Colors.blueGrey;
    }
  }

  Widget _resultView(Map<String, dynamic> data) {
    final level = data['risk_level'] as String;
    final color = _riskColor(level);

    final emergency =
        level == 'Emergency' || data['emergency_override'] == true;

    final reasons = data['main_reasons'] as List;
    final alerts = data['alerts_created'] as List;
    final referral = data['referral'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (emergency || _hasDangerSign) _notice(urgent: true),

        _notice(),

        _section(
          _tr('Maternal Assessment Result', 'মাতৃস্বাস্থ্য মূল্যায়নের ফলাফল'),
        ),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.favorite_outline, color: color, size: 48),
                const SizedBox(height: 12),
                Text(
                  _riskLabel(level),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                if (data['emergency_override'] == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _tr(
                        'Emergency override active',
                        'জরুরি অবস্থা শনাক্তকরণ সক্রিয়',
                      ),
                      style: TextStyle(
                        color: Colors.red.shade900,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                Text(
                  '${data['risk_score']}',
                  style: TextStyle(
                    color: color,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _tr(
                    'Rule-based score (not a percentage)',
                    'নিয়মভিত্তিক স্কোর (শতাংশ নয়)',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  '${_tr('Raw score', 'মূল স্কোর')}: '
                  '${data['raw_score']}',
                ),
                Text(
                  '${_tr('Pregnancy week', 'গর্ভাবস্থার সপ্তাহ')}: '
                  '${data['pregnancy_week']}',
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
                    'Delivery and medical response '
                        'are not confirmed.',
                    'অ্যালার্ট পৌঁছানো বা চিকিৎসাসেবা '
                        'নিশ্চিত নয়।',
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
                ? _tr('Maternal Assessment', 'মাতৃস্বাস্থ্য মূল্যায়ন')
                : _tr('Maternal Risk Result', 'মাতৃস্বাস্থ্য ঝুঁকির ফলাফল'),
          ),
        ),
        body: _result == null ? _form() : _resultView(_result!),
      ),
    );
  }
}
