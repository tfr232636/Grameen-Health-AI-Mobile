import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'patient_service.dart';
import 'patient_maternal_assessment_screen.dart';
import 'patient_general_assessment_screen.dart';
import 'patient_health_profile_screen.dart';

class PatientLiveDashboard extends StatefulWidget {
  const PatientLiveDashboard({super.key});

  @override
  State<PatientLiveDashboard> createState() => _PatientLiveDashboardState();
}

class _PatientLiveDashboardState extends State<PatientLiveDashboard> {
  static const _green = Color(0xFF15803D);

  final PatientService _service = PatientService();

  late Future<PatientDashboardData> _future;

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  @override
  void initState() {
    super.initState();
    _future = _service.getDashboard();
  }

  // ===================================================
  // REFRESH DASHBOARD
  // ===================================================

  Future<void> _reload() async {
    if (!mounted) return;

    final next = _service.getDashboard();

    setState(() => _future = next);

    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error.
    }
  }

  // ===================================================
  // HEALTH PROFILE NAVIGATION
  // ===================================================

  Future<void> _openMaternal(int patientId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientMaternalAssessmentScreen(
          patientId: patientId,
          service: _service,
        ),
      ),
    );

    if (!mounted) return;

    await _reload();
  }

  Future<void> _openGeneral(int patientId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientGeneralAssessmentScreen(
          patientId: patientId,
          service: _service,
        ),
      ),
    );

    if (!mounted) return;

    await _reload();
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientHealthProfileScreen(service: _service),
      ),
    );

    if (!mounted) return;

    await _reload();
  }

  String _value(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return _tr('Not available', 'তথ্য পাওয়া যায়নি');
    }

    return value.toString();
  }

  String _date(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) {
      return _tr('Not available', 'তথ্য পাওয়া যায়নি');
    }

    return MaterialLocalizations.of(context).formatShortDate(date.toLocal());
  }

  String _status(Object? value) {
    final status = value?.toString().toLowerCase();

    switch (status) {
      case 'pending':
        return _tr('Pending', 'অপেক্ষমাণ');
      case 'reviewed':
        return _tr('Reviewed', 'পর্যালোচিত');
      case 'completed':
        return _tr('Completed', 'সম্পন্ন');
      case 'accepted':
        return _tr('Accepted', 'গৃহীত');
      case 'rejected':
        return _tr('Rejected', 'প্রত্যাখ্যাত');
      case 'in_progress':
        return _tr('In progress', 'চলমান');
      default:
        return _value(value);
    }
  }

  String _riskLevel(Object? value) {
    if (value?.toString().toLowerCase() == 'emergency') {
      return _tr('Emergency', 'জরুরি অবস্থা');
    }
    switch (value?.toString().toLowerCase()) {
      case 'low':
      case 'low risk':
        return _tr('Low', 'কম');
      case 'medium':
      case 'medium risk':
      case 'mid risk':
      case 'moderate risk':
      case 'moderate':
        return _tr('Moderate', 'মাঝারি');
      case 'high':
      case 'high risk':
        return _tr('High', 'উচ্চ');
      case 'critical':
        return _tr('Critical', 'গুরুতর');
      default:
        return _value(value);
    }
  }

  Color _riskColor(Object? value) {
    if (value?.toString().toLowerCase() == 'emergency') {
      return Colors.red.shade800;
    }
    switch (value?.toString().toLowerCase()) {
      case 'high':
      case 'high risk':
      case 'critical':
        return Colors.red.shade800;
      case 'medium':
      case 'medium risk':
      case 'mid risk':
      case 'moderate risk':
      case 'moderate':
        return Colors.orange.shade800;
      case 'low':
      case 'low risk':
        return _green;
      default:
        return Colors.blueGrey;
    }
  }

  String _caseType(Object? value) {
    switch (value?.toString().toLowerCase()) {
      case 'general':
        return _tr('General', 'সাধারণ');
      case 'maternal':
        return _tr('Maternal', 'মাতৃস্বাস্থ্য');
      default:
        return _value(value);
    }
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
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

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String message,
    Color color = _green,
  }) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, color: color, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(message),
        ),
      ),
    );
  }

  Widget _label(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(value),
        ],
      ),
    );
  }

  // ===================================================
  // PATIENT PROFILE SUMMARY
  // ===================================================

  Widget _profileCard(PatientDashboardData data) {
    return Card(
      color: const Color(0xFFDCFCE7),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.account_circle_outlined, color: _green, size: 46),
            const SizedBox(height: 12),
            Text(
              data.profileExists
                  ? '${_tr('Welcome', 'স্বাগতম')}, '
                        '${data.patientName ?? ''}'
                  : _tr(
                      'Welcome to Grameen Health AI',
                      'গ্রামীণ হেলথ এআই-তে স্বাগতম',
                    ),
              style: const TextStyle(
                color: Color(0xFF166534),
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              data.profileExists
                  ? _tr(
                      'Your health profile is available.',
                      'আপনার স্বাস্থ্য প্রোফাইল তৈরি রয়েছে।',
                    )
                  : _tr(
                      'Complete your health profile to '
                          'start using healthcare features.',
                      'স্বাস্থ্যসেবা ফিচার ব্যবহার করতে '
                          'আপনার স্বাস্থ্য প্রোফাইল তৈরি করুন।',
                    ),
            ),
            if (data.profileExists && data.isPregnant) ...[
              const SizedBox(height: 12),
              Text(
                _tr('Maternal health profile', 'মাতৃস্বাস্থ্য প্রোফাইল'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _green,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _green),
                onPressed: _openProfile,
                icon: Icon(
                  data.profileExists
                      ? Icons.edit_outlined
                      : Icons.person_add_outlined,
                ),
                label: Text(
                  data.profileExists
                      ? _tr(
                          'View / Edit Health Profile',
                          'স্বাস্থ্য প্রোফাইল দেখুন / সম্পাদনা করুন',
                        )
                      : _tr(
                          'Create Health Profile',
                          'স্বাস্থ্য প্রোফাইল তৈরি করুন',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // LATEST RISK RESULT
  // ===================================================

  Widget _riskCard(Map<String, dynamic>? risk) {
    if (risk == null) {
      return _infoCard(
        icon: Icons.monitor_heart_outlined,
        title: _tr('No assessment yet', 'এখনো স্বাস্থ্য মূল্যায়ন হয়নি'),
        message: _tr(
          'No risk assessment is recorded.',
          'কোনো ঝুঁকি মূল্যায়ন রেকর্ড পাওয়া যায়নি।',
        ),
      );
    }

    final color = _riskColor(risk['risk_level']);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_tr('Risk Level', 'ঝুঁকির মাত্রা')}: '
              '${_riskLevel(risk['risk_level'])}',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _label(
              _tr('Assessment Type', 'মূল্যায়নের ধরন'),
              _caseType(risk['case_type']),
            ),
            _label(
              _tr('Risk Score', 'ঝুঁকির স্কোর'),
              _value(risk['risk_score']),
            ),
            _label(
              _tr('Unvalidated Engine Output', 'যাচাইবিহীন ইঞ্জিনের ফলাফল'),
              _value(risk['recommendation']),
            ),
            _label(
              _tr('Assessment Date', 'মূল্যায়নের তারিখ'),
              _date(risk['created_at']),
            ),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // LATEST REFERRAL
  // ===================================================

  Widget _referralCard(Map<String, dynamic>? referral) {
    if (referral == null) {
      return _infoCard(
        icon: Icons.medical_services_outlined,
        title: _tr('No doctor referral', 'কোনো চিকিৎসক রেফারেল নেই'),
        message: _tr(
          'No referral has been recorded.',
          'কোনো রেফারেল রেকর্ড পাওয়া যায়নি।',
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(
              _tr('Referral Status', 'রেফারেলের অবস্থা'),
              _status(referral['status']),
            ),
            _label(
              _tr('Referral Type', 'রেফারেলের ধরন'),
              _value(referral['referral_type']),
            ),
            _label(
              _tr('Doctor', 'চিকিৎসক'),
              referral['doctor'] == null
                  ? _tr('Not assigned yet', 'এখনো নির্ধারণ করা হয়নি')
                  : _value(referral['doctor']),
            ),
            _label(_tr('Reason', 'কারণ'), _value(referral['reason'])),
            _label(
              _tr('Referral Date', 'রেফারেলের তারিখ'),
              _date(referral['created_at']),
            ),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // DOCTOR RECOMMENDATIONS
  // ===================================================

  Widget _doctorNoteCard(Map<String, dynamic>? note) {
    if (note == null) {
      return _infoCard(
        icon: Icons.description_outlined,
        title: _tr('No doctor recommendations', 'কোনো চিকিৎসকের পরামর্শ নেই'),
        message: _tr(
          'Doctor review notes will appear here.',
          'চিকিৎসকের পর্যালোচনা ও পরামর্শ এখানে দেখা যাবে।',
        ),
      );
    }

    final bangla = Localizations.localeOf(context).languageCode == 'bn';

    final translated = note['note_bn']?.toString();

    final hasTranslation = translated != null && translated.trim().isNotEmpty;

    final text = bangla && hasTranslation ? translated : note['note'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(_tr('Doctor', 'চিকিৎসক'), _value(note['doctor'])),
            _label(_tr('Doctor Note', 'চিকিৎসকের পরামর্শ'), _value(text)),
            if (bangla && !hasTranslation)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'অনুমোদিত বাংলা অনুবাদ পাওয়া যায়নি। '
                  'মূল পরামর্শ প্রদর্শিত হচ্ছে।',
                  style: TextStyle(color: Colors.orange.shade900),
                ),
              ),
            _label(
              _tr('Review Date', 'পর্যালোচনার তারিখ'),
              _date(note['created_at']),
            ),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // DASHBOARD CONTENT
  // ===================================================

  Widget _buildDashboard(PatientDashboardData data) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Icon(Icons.favorite_outline, color: _green, size: 32),
              ),
              Expanded(
                flex: 5,
                child: Text(
                  _tr('Patient Dashboard', 'রোগীর ড্যাশবোর্ড'),
                  style: const TextStyle(
                    color: _green,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: _reload,
                tooltip: _tr('Refresh', 'রিফ্রেশ করুন'),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _profileCard(data),

          if (data.profileExists) ...[
            if (data.isPregnant && data.patientId != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => _openMaternal(data.patientId!),
                icon: const Icon(Icons.favorite_outline),
                label: Text(
                  _tr('Maternal Health Assessment', 'মাতৃস্বাস্থ্য মূল্যায়ন'),
                ),
              ),
            ],
            const SizedBox(height: 16),

            if (data.patientId != null)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => _openGeneral(data.patientId!),
                icon: const Icon(Icons.monitor_heart_outlined),
                label: Text(
                  _tr('General Health Assessment', 'সাধারণ স্বাস্থ্য মূল্যায়ন'),
                ),
              ),

            _section(
              _tr('Latest Health Assessment', 'সর্বশেষ স্বাস্থ্য মূল্যায়ন'),
            ),
            _riskCard(data.latestRisk),

            _section(_tr('Doctor Referral', 'চিকিৎসক রেফারেল')),
            _referralCard(data.latestReferral),

            _section(_tr('Doctor Recommendations', 'চিকিৎসকের পরামর্শ')),
            _doctorNoteCard(data.latestDoctorNote),
          ],

          const SizedBox(height: 20),

          _infoCard(
            icon: Icons.info_outline,
            title: _tr(
              'Important Health Information',
              'গুরুত্বপূর্ণ স্বাস্থ্য তথ্য',
            ),
            message: _tr(
              'This research prototype is not a diagnostic '
                  'tool. Risk results do not replace medical '
                  'advice. Seek urgent medical help for '
                  'serious symptoms.',
              'এই গবেষণামূলক অ্যাপ রোগ নির্ণয়ের যন্ত্র নয়। '
                  'ঝুঁকি মূল্যায়ন চিকিৎসকের পরামর্শের বিকল্প নয়। '
                  'গুরুতর উপসর্গ হলে জরুরি চিকিৎসাসেবা নিন।',
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _errorMessage(Object? error) {
    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 401) {
        return _tr(
          'Session expired. Please log in again.',
          'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।',
        );
      }

      if (status == 403) {
        return _tr(
          'Patient account permission required.',
          'রোগীর অ্যাকাউন্টের অনুমতি প্রয়োজন।',
        );
      }
    }

    return _tr(
      'Unable to load your dashboard.',
      'আপনার ড্যাশবোর্ড লোড করা যায়নি।',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PatientDashboardData>(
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
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage(snapshot.error),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: Text(_tr('Try Again', 'আবার চেষ্টা করুন')),
                  ),
                ],
              ),
            ),
          );
        }

        return _buildDashboard(snapshot.data!);
      },
    );
  }
}
