import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'chw_service.dart';
import 'chw_patient_management_screen.dart';

enum ChwPage { home, patients, alerts }

class ChwLiveScreen extends StatefulWidget {
  const ChwLiveScreen({
    super.key,
    required this.page,
    this.onPatients,
    this.onAlerts,
  });

  final ChwPage page;
  final VoidCallback? onPatients;
  final VoidCallback? onAlerts;

  @override
  State<ChwLiveScreen> createState() => _ChwLiveScreenState();
}

class _ChwData {
  const _ChwData({
    this.patients = const [],
    this.cases = const [],
    this.alerts = const [],
  });

  final List<Map<String, dynamic>> patients;
  final List<Map<String, dynamic>> cases;
  final List<Map<String, dynamic>> alerts;

  int get unreadCount =>
      alerts.where((item) => item['status'] == 'unread').length;
}

class _ChwLiveScreenState extends State<ChwLiveScreen> {
  static const _green = Color(0xFF15803D);

  final ChwService _service = ChwService();

  late Future<_ChwData> _future;

  String _query = '';
  bool _unreadOnly = false;
  bool _updating = false;

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ChwData> _load() async {
    switch (widget.page) {
      case ChwPage.home:
        final responses = await Future.wait([
          _service.getPatients(),
          _service.getHighRiskCases(),
          _service.getAlerts(),
        ]);

        return _ChwData(
          patients: responses[0],
          cases: responses[1],
          alerts: responses[2],
        );

      case ChwPage.patients:
        return _ChwData(patients: await _service.getPatients());

      case ChwPage.alerts:
        return _ChwData(alerts: await _service.getAlerts());
    }
  }

  Future<void> _reload() async {
    if (!mounted) return;

    final next = _load();

    setState(() => _future = next);

    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error.
    }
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
      return _tr('Date unavailable', 'তারিখ পাওয়া যায়নি');
    }

    final local = date.toLocal();

    final localization = MaterialLocalizations.of(context);

    return '${localization.formatShortDate(local)} '
        '${localization.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  String _riskLabel(Object? risk) {
    switch (risk) {
      case 'Low Risk':
        return _tr('Low Risk', 'কম ঝুঁকি');
      case 'Moderate Risk':
        return _tr('Moderate Risk', 'মাঝারি ঝুঁকি');
      case 'High Risk':
        return _tr('High Risk', 'উচ্চ ঝুঁকি');
      case 'Emergency':
        return _tr('Emergency', 'জরুরি অবস্থা');
      default:
        return _value(risk);
    }
  }

  Color _riskColor(Object? risk) {
    switch (risk) {
      case 'High Risk':
      case 'Emergency':
        return Colors.red.shade800;
      case 'Moderate Risk':
        return Colors.orange.shade800;
      case 'Low Risk':
        return _green;
      default:
        return Colors.blueGrey;
    }
  }

  String _caseType(Object? value) {
    switch (value) {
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

  Widget _notice() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          _tr(
            'Research prototype. Synthetic patient data only. '
                'Recorded risk scores are not validated diagnoses. '
                'Alert records do not confirm medical response.',
            'গবেষণামূলক অ্যাপ। শুধু পরীক্ষামূলক রোগীর তথ্য '
                'ব্যবহার করুন। ঝুঁকির স্কোর যাচাইকৃত রোগ নির্ণয় নয়। '
                'অ্যালার্ট রেকর্ড চিকিৎসাসেবা নিশ্চিত করে না।',
          ),
        ),
      ),
    );
  }

  Widget _empty(IconData icon, String message) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: _green, size: 30),
        title: Text(message),
      ),
    );
  }

  Widget _heading(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: _green, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 23,
              color: _green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          onPressed: _updating ? null : _reload,
          tooltip: _tr('Refresh', 'রিফ্রেশ করুন'),
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  // ===================================================
  // DASHBOARD
  // ===================================================

  Widget _metric(
    String label,
    int count,
    IconData icon, {
    Color color = _green,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color, size: 28),
        title: Text(label),
        trailing: Text(
          '$count',
          style: TextStyle(
            color: color,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _riskCase(Map<String, dynamic> item) {
    final color = _riskColor(item['risk_level']);

    return Card(
      child: ExpansionTile(
        leading: Icon(Icons.monitor_heart_outlined, color: color),
        title: Text(
          _value(item['patient_name']),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${_riskLabel(item['risk_level'])} · '
          '${_caseType(item['case_type'])}\n'
          '${_date(item['created_at'])}',
          style: TextStyle(color: color),
        ),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_tr('Patient ID', 'রোগীর আইডি')}: '
            '${item['patient']}',
          ),
          const SizedBox(height: 8),
          Text(
            '${_tr('Recorded score', 'সংরক্ষিত স্কোর')}: '
            '${_value(item['risk_score'])}',
          ),
          const SizedBox(height: 8),
          Text(
            _tr('Unvalidated engine output', 'যাচাইবিহীন ইঞ্জিনের ফলাফল'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(_value(item['main_reasons'])),
          const SizedBox(height: 8),
          Text(_value(item['recommendation'])),
          if (item['risk_level'] == 'Emergency') ...[
            const SizedBox(height: 12),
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
          ],
        ],
      ),
    );
  }

  List<Widget> _dashboard(_ChwData data) {
    return [
      _heading(
        Icons.health_and_safety_outlined,
        _tr('CHW Dashboard', 'স্বাস্থ্যকর্মীর ড্যাশবোর্ড'),
      ),
      const SizedBox(height: 16),
      Card(
        color: const Color(0xFFDCFCE7),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.groups_outlined, color: _green, size: 42),
              const SizedBox(height: 12),
              Text(
                _tr('Community Health Worker', 'কমিউনিটি স্বাস্থ্যকর্মী'),
                style: const TextStyle(
                  color: _green,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _tr(
                  'Manage authorized patients and view '
                      'recorded assessments and alerts.',
                  'অনুমোদিত রোগী এবং তাদের সংরক্ষিত '
                      'মূল্যায়ন ও অ্যালার্ট দেখুন।',
                ),
              ),
            ],
          ),
        ),
      ),
      _section(_tr('Overview', 'সারসংক্ষেপ')),
      _metric(
        _tr('Accessible patients', 'অনুমোদিত রোগী'),
        data.patients.length,
        Icons.people_outline,
      ),
      _metric(
        _tr('High-risk records', 'উচ্চ ঝুঁকির রেকর্ড'),
        data.cases.length,
        Icons.monitor_heart_outlined,
        color: Colors.orange.shade800,
      ),
      _metric(
        _tr('Unread alerts', 'অপঠিত অ্যালার্ট'),
        data.unreadCount,
        Icons.notifications_active_outlined,
        color: Colors.red.shade800,
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: widget.onPatients,
        icon: const Icon(Icons.people_outline),
        label: Text(_tr('Patient List', 'রোগীর তালিকা')),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: widget.onAlerts,
        icon: const Icon(Icons.notifications_outlined),
        label: Text(_tr('View Alerts', 'অ্যালার্ট দেখুন')),
      ),
      _section(_tr('Recorded High-risk Cases', 'সংরক্ষিত উচ্চ ঝুঁকির রেকর্ড')),
      if (data.cases.isEmpty)
        _empty(
          Icons.monitor_heart_outlined,
          _tr(
            'No accessible high-risk records.',
            'অনুমোদিত উচ্চ ঝুঁকির রেকর্ড নেই।',
          ),
        ),
      for (final item in data.cases) _riskCase(item),
    ];
  }

  // ===================================================
  // PATIENT LIST
  // ===================================================

  Future<void> _addPatient() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ChwPatientFormScreen(service: _service),
      ),
    );

    if (!mounted) return;

    await _reload();

    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _tr(
            'Patient registered successfully.',
            'রোগী সফলভাবে নিবন্ধিত হয়েছে।',
          ),
        ),
      ),
    );
  }

  Future<void> _openPatient(int patientId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ChwPatientDetailScreen(patientId: patientId, service: _service),
      ),
    );

    if (!mounted) return;

    await _reload();
  }

  Widget _patientCard(Map<String, dynamic> patient) {
    final location =
        [patient['village'], patient['upazila'], patient['district']]
            .where((item) => item != null && item.toString().trim().isNotEmpty)
            .join(', ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => _openPatient(patient['id'] as int),
              trailing: const Icon(Icons.chevron_right),
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(
                _value(patient['name']),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${_tr('Patient ID', 'রোগীর আইডি')}: '
                '${patient['id']}\n'
                '${_tr('Age', 'বয়স')}: '
                '${_value(patient['age'])}',
              ),
            ),
            if (location.isNotEmpty) Text(location),
            const SizedBox(height: 8),
            if (patient['pregnancy_status'] == 'yes')
              Text(
                _tr('Maternal health profile', 'মাতৃস্বাস্থ্য প্রোফাইল'),
                style: const TextStyle(
                  color: _green,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _patients(_ChwData data) {
    final query = _query.trim().toLowerCase();

    final filtered = data.patients.where((item) {
      final name = item['name']?.toString().toLowerCase() ?? '';

      return name.contains(query) || item['id'].toString().contains(query);
    }).toList();

    return [
      _heading(Icons.people_outline, _tr('Patient List', 'রোগীর তালিকা')),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _addPatient,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(_tr('Add New Patient', 'নতুন রোগী নিবন্ধন')),
      ),
      const SizedBox(height: 14),
      TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          labelText: _tr(
            'Search by name or patient ID',
            'নাম বা রোগীর আইডি দিয়ে খুঁজুন',
          ),
        ),
        onChanged: (value) {
          setState(() => _query = value);
        },
      ),
      const SizedBox(height: 14),
      Text(
        '${_tr('Showing', 'প্রদর্শিত')}: '
        '${filtered.length} / ${data.patients.length}',
      ),
      const SizedBox(height: 12),
      if (filtered.isEmpty)
        _empty(
          Icons.people_outline,
          _tr('No matching authorized patients.', 'অনুমোদিত রোগী পাওয়া যায়নি।'),
        ),
      for (final patient in filtered) _patientCard(patient),
    ];
  }

  // ===================================================
  // ALERT MANAGEMENT
  // ===================================================

  Future<void> _markRead(int alertId) async {
    if (_updating) return;

    setState(() => _updating = true);

    try {
      await _service.markAlertRead(alertId);

      if (!mounted) return;

      await _reload();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              'Alert marked as read.',
              'অ্যালার্ট পঠিত হিসেবে চিহ্নিত হয়েছে।',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              'Alert update could not be confirmed. Refresh.',
              'অ্যালার্ট আপডেট নিশ্চিত করা যায়নি। রিফ্রেশ করুন।',
            ),
          ),
        ),
      );

      await _reload();
    } finally {
      if (mounted) {
        setState(() => _updating = false);
      }
    }
  }

  Widget _alertCard(Map<String, dynamic> item) {
    final unread = item['status'] == 'unread';
    final color = _riskColor(item['risk_level']);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active_outlined, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _value(item['patient_name']),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _riskLabel(item['risk_level']),
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(_value(item['message'])),
            const SizedBox(height: 10),
            Text(
              '${_tr('Patient ID', 'রোগীর আইডি')}: '
              '${item['patient']}',
            ),
            Text(_date(item['created_at'])),
            const SizedBox(height: 10),
            Text(
              unread ? _tr('Unread', 'অপঠিত') : _tr('Read', 'পঠিত'),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: unread ? color : _green,
              ),
            ),
            if (unread) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _updating
                    ? null
                    : () => _markRead(item['id'] as int),
                icon: const Icon(Icons.done),
                label: Text(_tr('Mark as Read', 'পঠিত হিসেবে চিহ্নিত করুন')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _alerts(_ChwData data) {
    final filtered = _unreadOnly
        ? data.alerts.where((item) => item['status'] == 'unread').toList()
        : data.alerts;

    return [
      _heading(
        Icons.notifications_outlined,
        _tr('CHW Alerts', 'স্বাস্থ্যকর্মীর অ্যালার্ট'),
      ),
      const SizedBox(height: 16),
      _metric(
        _tr('Unread alerts', 'অপঠিত অ্যালার্ট'),
        data.unreadCount,
        Icons.notifications_active_outlined,
        color: Colors.red.shade800,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(_tr('Unread only', 'শুধু অপঠিত অ্যালার্ট')),
        value: _unreadOnly,
        onChanged: (value) {
          setState(() => _unreadOnly = value);
        },
      ),
      if (filtered.isEmpty)
        _empty(
          Icons.notifications_none,
          _tr('No matching alerts.', 'কোনো অ্যালার্ট পাওয়া যায়নি।'),
        ),
      for (final item in filtered) _alertCard(item),
    ];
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
          'CHW account permission required.',
          'স্বাস্থ্যকর্মীর অ্যাকাউন্টের অনুমতি প্রয়োজন।',
        );
      }
    }

    return _tr(
      'Unable to load CHW records.',
      'স্বাস্থ্যকর্মীর রেকর্ড লোড করা যায়নি।',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ChwData>(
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
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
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

        final data = snapshot.data!;

        final children = switch (widget.page) {
          ChwPage.home => _dashboard(data),
          ChwPage.patients => _patients(data),
          ChwPage.alerts => _alerts(data),
        };

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              ...children,
              const SizedBox(height: 20),
              _notice(),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
