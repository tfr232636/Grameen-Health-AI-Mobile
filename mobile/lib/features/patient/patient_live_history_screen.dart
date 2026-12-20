import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'patient_service.dart';

class PatientLiveHistoryScreen extends StatefulWidget {
  const PatientLiveHistoryScreen({super.key, this.patientId});

  final int? patientId;

  @override
  State<PatientLiveHistoryScreen> createState() =>
      _PatientLiveHistoryScreenState();
}

class _PatientLiveHistoryScreenState extends State<PatientLiveHistoryScreen> {
  static const _green = Color(0xFF15803D);

  final PatientService _service = PatientService();

  late Future<Map<String, dynamic>?> _future;

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  // ===================================================
  // LOAD OWN MEDICAL HISTORY
  // ===================================================

  Future<Map<String, dynamic>?> _load() async {
    final patientId = widget.patientId ?? (await _service.getMyProfile())?.id;

    if (patientId == null) {
      return null;
    }

    final data = await _service.getHistory(patientId);

    if (data['patient'] is! Map ||
        data['patient']['id'] != patientId ||
        data['summary'] is! Map ||
        data['timeline'] is! List) {
      throw const FormatException('Invalid patient history response.');
    }

    final summary = data['summary'] as Map;

    for (final key in const [
      'general_records',
      'maternal_records',
      'risk_results',
      'referrals',
      'doctor_notes',
    ]) {
      final count = summary[key];

      if (count is! int || count < 0) {
        throw const FormatException('Invalid history summary.');
      }
    }

    for (final event in data['timeline'] as List) {
      if (event is! Map ||
          event['event_type'] is! String ||
          event['details'] is! Map) {
        throw const FormatException('Invalid timeline event.');
      }
    }

    return data;
  }

  Future<void> _reload() async {
    if (!mounted) return;

    final next = _load();

    setState(() => _future = next);

    try {
      await next;
    } catch (_) {
      // FutureBuilder handles the request error.
    }
  }

  // ===================================================
  // LOCALIZED LABELS
  // ===================================================

  String _value(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return _tr('Not available', 'তথ্য পাওয়া যায়নি');
    }

    return value.toString();
  }

  String _date(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) {
      return _tr('Date unavailable', 'তারিখ পাওয়া যায়নি');
    }

    final local = date.toLocal();
    final localization = MaterialLocalizations.of(context);

    return '${localization.formatShortDate(local)} '
        '${localization.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  String _riskLabel(Object? value) {
    switch (value) {
      case 'Low Risk':
        return _tr('Low Risk', 'কম ঝুঁকি');
      case 'Moderate Risk':
        return _tr('Moderate Risk', 'মাঝারি ঝুঁকি');
      case 'High Risk':
        return _tr('High Risk', 'উচ্চ ঝুঁকি');
      case 'Emergency':
        return _tr('Emergency', 'জরুরি অবস্থা');
      default:
        return _value(value);
    }
  }

  Color _riskColor(Object? value) {
    switch (value) {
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

  String _status(Object? value) {
    switch (value) {
      case 'pending':
        return _tr('Pending', 'অপেক্ষমাণ');
      case 'reviewed':
        return _tr('Reviewed', 'পর্যালোচিত');
      case 'completed':
        return _tr('Completed', 'সম্পন্ন');
      default:
        return _value(value);
    }
  }

  String _eventTitle(Map event) {
    switch (event['event_type']) {
      case 'general_triage':
        return _tr('General Symptom Assessment', 'সাধারণ স্বাস্থ্য মূল্যায়ন');
      case 'maternal_assessment':
        return _tr('Maternal Assessment', 'মাতৃস্বাস্থ্য মূল্যায়ন');
      case 'risk_result':
        return _tr('Recorded Risk Result', 'সংরক্ষিত ঝুঁকির ফলাফল');
      case 'referral':
        return _tr('Referral', 'রেফারেল');
      case 'doctor_note':
        return _tr('Doctor Review', 'চিকিৎসকের পর্যালোচনা');
      default:
        return _value(event['title']);
    }
  }

  IconData _eventIcon(Object? type) {
    switch (type) {
      case 'general_triage':
        return Icons.monitor_heart_outlined;
      case 'maternal_assessment':
        return Icons.favorite_outline;
      case 'risk_result':
        return Icons.analytics_outlined;
      case 'referral':
        return Icons.medical_services_outlined;
      case 'doctor_note':
        return Icons.description_outlined;
      default:
        return Icons.history;
    }
  }

  // ===================================================
  // HISTORY SUMMARY
  // ===================================================

  Widget _summaryRow(String title, Object? count) {
    return ListTile(
      title: Text(title),
      trailing: Text(
        _value(count),
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: _green,
        ),
      ),
    );
  }

  Widget _summary(Map data) {
    return Card(
      child: Column(
        children: [
          _summaryRow(
            _tr('General Assessments', 'সাধারণ মূল্যায়ন'),
            data['general_records'],
          ),
          const Divider(height: 1),
          _summaryRow(
            _tr('Maternal Assessments', 'মাতৃস্বাস্থ্য মূল্যায়ন'),
            data['maternal_records'],
          ),
          const Divider(height: 1),
          _summaryRow(
            _tr('Risk Results', 'ঝুঁকির ফলাফল'),
            data['risk_results'],
          ),
          const Divider(height: 1),
          _summaryRow(_tr('Referrals', 'রেফারেল'), data['referrals']),
          const Divider(height: 1),
          _summaryRow(
            _tr('Doctor Notes', 'চিকিৎসকের পরামর্শ'),
            data['doctor_notes'],
          ),
        ],
      ),
    );
  }

  Widget _line(String label, Object? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(_value(value)),
        ],
      ),
    );
  }

  // ===================================================
  // TIMELINE CONTENT
  // ===================================================

  List<Widget> _eventDetails(Map event) {
    final details = event['details'] as Map;

    switch (event['event_type']) {
      case 'general_triage':
        return [
          _line(_tr('Symptoms', 'উপসর্গ'), details['symptoms']),
          _line(
            _tr('Temperature (°F)', 'তাপমাত্রা (°F)'),
            details['temperature'],
          ),
        ];

      case 'maternal_assessment':
        return [
          _line(
            _tr('Pregnancy week', 'গর্ভাবস্থার সপ্তাহ'),
            details['pregnancy_week'],
          ),
          _line(
            _tr('Blood pressure (mmHg)', 'রক্তচাপ (mmHg)'),
            details['blood_pressure'],
          ),
          _line(
            _tr('Hemoglobin (g/dL)', 'হিমোগ্লোবিন (g/dL)'),
            details['hemoglobin'],
          ),
        ];

      case 'risk_result':
        return [
          Text(
            _riskLabel(details['risk_level']),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _riskColor(details['risk_level']),
            ),
          ),
          const SizedBox(height: 12),
          _line(
            _tr(
              'Rule-based score (not a percentage)',
              'নিয়মভিত্তিক স্কোর (শতাংশ নয়)',
            ),
            details['risk_score'],
          ),
          _line(
            _tr('Unvalidated Engine Output', 'যাচাইবিহীন ইঞ্জিনের ফলাফল'),
            details['recommendation'],
          ),
          if (details['risk_level'] == 'Emergency')
            Text(
              _tr(
                'Historical emergency classification. '
                    'If serious symptoms are present now, '
                    'seek urgent medical care.',
                'এটি পূর্ববর্তী জরুরি অবস্থার রেকর্ড। '
                    'বর্তমানে গুরুতর উপসর্গ থাকলে '
                    'জরুরি চিকিৎসাসেবা নিন।',
              ),
              style: TextStyle(color: Colors.red.shade900),
            ),
        ];

      case 'referral':
        return [
          _line(_tr('Referral type', 'রেফারেলের ধরন'), event['title']),
          _line(_tr('Status', 'অবস্থা'), _status(details['status'])),
          _line(_tr('Reason', 'কারণ'), details['reason']),
          Text(
            _tr(
              'A referral record does not confirm '
                  'medical response or alert delivery.',
              'রেফারেল রেকর্ড চিকিৎসাসেবা বা '
                  'অ্যালার্ট পৌঁছানো নিশ্চিত করে না।',
            ),
          ),
        ];

      case 'doctor_note':
        final bangla = Localizations.localeOf(context).languageCode == 'bn';

        final translated = details['note_bn']?.toString();

        final approvedTranslation =
            translated != null && translated.trim().isNotEmpty;

        return [
          _line(_tr('Doctor', 'চিকিৎসক'), details['doctor']),
          _line(
            _tr('Doctor note', 'চিকিৎসকের পরামর্শ'),
            bangla && approvedTranslation ? translated : details['note'],
          ),
          if (bangla && !approvedTranslation)
            const Text(
              'অনুমোদিত বাংলা অনুবাদ পাওয়া যায়নি। '
              'মূল পরামর্শ প্রদর্শিত হচ্ছে।',
            ),
        ];

      default:
        return [
          Text(
            _tr(
              'Additional record details unavailable.',
              'অতিরিক্ত রেকর্ডের তথ্য পাওয়া যায়নি।',
            ),
          ),
        ];
    }
  }

  Widget _timelineCard(Map event) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(_eventIcon(event['event_type']), color: _green),
        title: Text(
          _eventTitle(event),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${_date(event['created_at'])}\n'
          '${_tr('Record ID', 'রেকর্ড আইডি')}: '
          '${_value(event['record_id'])}',
        ),
        initiallyExpanded: event['event_type'] == 'risk_result',
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: _eventDetails(event),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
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

  // ===================================================
  // MAIN HISTORY SCREEN
  // ===================================================

  Widget _history(Map<String, dynamic>? data) {
    final timeline = data == null
        ? <Map>[]
        : (data['timeline'] as List).cast<Map>();

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: _green, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _tr('Medical History', 'চিকিৎসার ইতিহাস'),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: _green,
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

          const SizedBox(height: 16),

          if (data == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _tr(
                    'Create your health profile from the '
                        'Home tab to view your medical history.',
                    'চিকিৎসার ইতিহাস দেখতে হোম ট্যাব থেকে '
                        'স্বাস্থ্য প্রোফাইল তৈরি করুন।',
                  ),
                ),
              ),
            )
          else ...[
            Card(
              color: const Color(0xFFDCFCE7),
              child: ListTile(
                leading: const Icon(Icons.person_outline, color: _green),
                title: Text(_value(data['patient']['name'])),
                subtitle: Text(
                  '${_tr('Patient ID', 'রোগীর আইডি')}: '
                  '${data['patient']['id']}',
                ),
              ),
            ),

            _section(_tr('History Summary', 'ইতিহাসের সারাংশ')),

            _summary(data['summary'] as Map),

            _section(_tr('Medical Timeline', 'চিকিৎসার সময়ক্রম')),

            if (timeline.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(
                    _tr(
                      'No medical records yet',
                      'এখনো কোনো চিকিৎসা রেকর্ড নেই',
                    ),
                  ),
                ),
              ),

            for (final event in timeline) _timelineCard(event),
          ],

          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _tr(
                  'Research prototype. These historical '
                      'records are not a diagnosis or an '
                      'assessment of your current condition.',
                  'গবেষণামূলক অ্যাপ। পূর্ববর্তী রেকর্ড '
                      'রোগ নির্ণয় বা বর্তমান স্বাস্থ্য অবস্থার '
                      'মূল্যায়ন নয়।',
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _errorMessage(Object? error) {
    if (error is DioException) {
      if (error.response?.statusCode == 401) {
        return _tr(
          'Session expired. Please log in again.',
          'সেশনের মেয়াদ শেষ। আবার লগইন করুন।',
        );
      }

      if (error.response?.statusCode == 403) {
        return _tr(
          'Medical record access denied.',
          'চিকিৎসা রেকর্ড দেখার অনুমতি নেই।',
        );
      }
    }

    return _tr(
      'Unable to load medical history.',
      'চিকিৎসার ইতিহাস লোড করা যায়নি।',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 12),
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

        return _history(snapshot.data);
      },
    );
  }
}
