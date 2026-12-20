import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'doctor_service.dart';

const _green = Color(0xFF15803D);

String _tr(BuildContext context, String en, String bn) =>
    Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

String _value(Object? value) =>
    value == null || value.toString().trim().isEmpty ? '-' : value.toString();

Map<String, dynamic> _map(Object? value) {
  if (value is! Map) {
    throw const FormatException('Invalid API object.');
  }
  return Map<String, dynamic>.from(value);
}

String _risk(BuildContext context, Object? value) {
  return switch (value) {
    'Emergency' => _tr(context, 'Emergency', 'জরুরি অবস্থা'),
    'High Risk' => _tr(context, 'High Risk', 'উচ্চ ঝুঁকি'),
    'Moderate Risk' => _tr(context, 'Moderate Risk', 'মাঝারি ঝুঁকি'),
    'Low Risk' => _tr(context, 'Low Risk', 'কম ঝুঁকি'),
    _ => _value(value),
  };
}

String _status(BuildContext context, Object? value) {
  return switch (value) {
    'pending' => _tr(context, 'Pending', 'অপেক্ষমাণ'),
    'reviewed' => _tr(context, 'Reviewed', 'পর্যালোচিত'),
    'completed' => _tr(context, 'Completed', 'সম্পন্ন'),
    'draft' => _tr(context, 'Draft', 'খসড়া'),
    'approved' => _tr(context, 'Approved', 'অনুমোদিত'),
    'rejected' => _tr(context, 'Rejected', 'প্রত্যাখ্যাত'),
    _ => _value(value),
  };
}

String _error(BuildContext context, Object? error) {
  if (error is DioException) {
    switch (error.response?.statusCode) {
      case 401:
        return _tr(
          context,
          'Session expired. Log in again.',
          'সেশনের মেয়াদ শেষ। আবার লগইন করুন।',
        );
      case 403:
      case 404:
        return _tr(
          context,
          'Access denied or record unavailable.',
          'অনুমতি নেই অথবা রেকর্ড পাওয়া যায়নি।',
        );
      case 409:
        return _tr(
          context,
          'Record state changed. Refresh first.',
          'রেকর্ডের অবস্থা পরিবর্তিত হয়েছে। রিফ্রেশ করুন।',
        );
      case 400:
        return _tr(
          context,
          'Invalid information. Check the input.',
          'তথ্য সঠিক নয়। ইনপুট পরীক্ষা করুন।',
        );
    }
  }

  return _tr(
    context,
    'Request could not be confirmed. Refresh.',
    'অনুরোধ নিশ্চিত করা যায়নি। রিফ্রেশ করুন।',
  );
}

Widget _notice(BuildContext context) => Card(
  color: const Color(0xFFDCFCE7),
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      _tr(
        context,
        'Research prototype. Synthetic records only. '
            'Risk scores are unvalidated. Alert records do not '
            'confirm medical response.',
        'গবেষণামূলক অ্যাপ। শুধু পরীক্ষামূলক রেকর্ড। '
            'ঝুঁকির স্কোর যাচাইকৃত নয়। অ্যালার্ট রেকর্ড '
            'চিকিৎসাসেবা নিশ্চিত করে না।',
      ),
    ),
  ),
);

Widget _section(String title) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 10),
  child: Text(
    title,
    style: const TextStyle(
      color: _green,
      fontWeight: FontWeight.bold,
      fontSize: 20,
    ),
  ),
);

Widget _line(String label, Object? value) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(_value(value)),
    ],
  ),
);

Widget _failure(BuildContext context, Object? error, VoidCallback reload) =>
    Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Colors.red),
            const SizedBox(height: 12),
            Text(_error(context, error), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: reload,
              child: Text(_tr(context, 'Refresh', 'রিফ্রেশ করুন')),
            ),
          ],
        ),
      ),
    );

enum DoctorPage { home, cases, alerts }

class DoctorLiveScreen extends StatefulWidget {
  const DoctorLiveScreen({
    super.key,
    required this.page,
    this.onCases,
    this.onAlerts,
  });

  final DoctorPage page;
  final VoidCallback? onCases;
  final VoidCallback? onAlerts;

  @override
  State<DoctorLiveScreen> createState() => _DoctorLiveScreenState();
}

class _DoctorLiveScreenState extends State<DoctorLiveScreen> {
  final _service = DoctorService();

  late Future<List<List<Map<String, dynamic>>>> _future;

  bool _busy = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<List<Map<String, dynamic>>>> _load() {
    return Future.wait([
      widget.page == DoctorPage.alerts
          ? Future.value(<Map<String, dynamic>>[])
          : _service.getCases(),
      widget.page == DoctorPage.cases
          ? Future.value(<Map<String, dynamic>>[])
          : _service.getAlerts(),
    ]);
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

  Future<void> _openCase(int id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DoctorCaseScreen(id: id, service: _service),
      ),
    );

    if (mounted) await _reload();
  }

  Future<void> _markRead(int id) async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      await _service.markRead(id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_error(context, error))));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _reload();
      }
    }
  }

  Widget _metric(String title, int count, IconData icon) => Card(
    child: ListTile(
      leading: Icon(icon, color: _green),
      title: Text(title),
      trailing: Text(
        '$count',
        style: const TextStyle(
          color: _green,
          fontSize: 25,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );

  Widget _caseCard(Map<String, dynamic> item) {
    final emergency = item['risk_level'] == 'Emergency';

    return Card(
      child: ListTile(
        leading: Icon(
          Icons.medical_services_outlined,
          color: emergency ? Colors.red : _green,
        ),
        title: Text(_value(item['patient_name'])),
        subtitle: Text(
          '${_risk(context, item['risk_level'])}\n'
          '${_value(item['referral_type'])}\n'
          '${_status(context, item['status'])} | ID: ${item['id']}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _openCase(item['id'] as int),
      ),
    );
  }

  Widget _alertCard(Map<String, dynamic> item) {
    final patient = _map(item['patient']);
    final referral = _map(item['referral']);
    final shared = item['is_shared'] == true;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _value(patient['name']),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _risk(context, item['risk_level']),
              style: TextStyle(
                color: Colors.red.shade800,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(_value(item['message'])),
            const SizedBox(height: 8),
            Text(
              item['status'] == 'unread'
                  ? _tr(context, 'Unread', 'অপঠিত')
                  : _tr(context, 'Read', 'পঠিত'),
            ),
            if (shared)
              Text(
                _tr(
                  context,
                  'Shared queue. Review the referral before marking read.',
                  'শেয়ার করা তালিকা। পঠিত করার আগে রেফারেল পর্যালোচনা করুন।',
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _openCase(referral['id'] as int),
              icon: const Icon(Icons.assignment_outlined),
              label: Text(_tr(context, 'Open Referral', 'রেফারেল দেখুন')),
            ),
            if (item['can_mark_read'] == true && item['status'] == 'unread')
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _markRead(item['id'] as int),
                icon: const Icon(Icons.done),
                label: Text(_tr(context, 'Mark as Read', 'পঠিত করুন')),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<List<Map<String, dynamic>>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _failure(context, snapshot.error, _reload);
        }

        final cases = [...snapshot.data![0]];
        final alerts = snapshot.data![1];

        cases.sort((a, b) {
          int priority(Map item) =>
              item['status'] == 'pending' && item['risk_level'] == 'Emergency'
              ? 0
              : item['status'] == 'pending'
              ? 1
              : 2;
          return priority(a).compareTo(priority(b));
        });

        final filtered = cases
            .where(
              (item) => '${item['patient_name']} ${item['id']}'
                  .toLowerCase()
                  .contains(_query.trim().toLowerCase()),
            )
            .toList();

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.medical_services_outlined,
                    color: _green,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      switch (widget.page) {
                        DoctorPage.home => _tr(
                          context,
                          'Doctor Dashboard',
                          'চিকিৎসকের ড্যাশবোর্ড',
                        ),
                        DoctorPage.cases => _tr(
                          context,
                          'Referred Cases',
                          'রেফারেল তালিকা',
                        ),
                        DoctorPage.alerts => _tr(
                          context,
                          'Doctor Alerts',
                          'চিকিৎসকের অ্যালার্ট',
                        ),
                      },
                      style: const TextStyle(
                        fontSize: 23,
                        color: _green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _busy ? null : _reload,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (widget.page == DoctorPage.home) ...[
                Card(
                  color: const Color(0xFFDCFCE7),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _tr(context, 'Doctor Workspace', 'চিকিৎসকের কর্মক্ষেত্র'),
                      style: const TextStyle(
                        color: _green,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                _section(_tr(context, 'Overview', 'সারসংক্ষেপ')),
                _metric(
                  _tr(context, 'Accessible referrals', 'অনুমোদিত রেফারেল'),
                  cases.length,
                  Icons.assignment_outlined,
                ),
                _metric(
                  _tr(context, 'Pending reviews', 'অপেক্ষমাণ পর্যালোচনা'),
                  cases.where((e) => e['status'] == 'pending').length,
                  Icons.pending_actions,
                ),
                _metric(
                  _tr(
                    context,
                    'Pending emergency referrals',
                    'অপেক্ষমাণ জরুরি রেফারেল',
                  ),
                  cases
                      .where(
                        (e) =>
                            e['status'] == 'pending' &&
                            e['risk_level'] == 'Emergency',
                      )
                      .length,
                  Icons.warning_amber_outlined,
                ),
                _metric(
                  _tr(context, 'Unread alerts', 'অপঠিত অ্যালার্ট'),
                  alerts.where((e) => e['status'] == 'unread').length,
                  Icons.notifications_outlined,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: widget.onCases,
                  child: Text(_tr(context, 'View Cases', 'রেফারেল দেখুন')),
                ),
                OutlinedButton(
                  onPressed: widget.onAlerts,
                  child: Text(_tr(context, 'View Alerts', 'অ্যালার্ট দেখুন')),
                ),
                _section(
                  _tr(context, 'Priority Referrals', 'অগ্রাধিকার রেফারেল'),
                ),
              ],

              if (widget.page == DoctorPage.cases)
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: _tr(
                      context,
                      'Search by name or referral ID',
                      'নাম বা রেফারেল আইডি দিয়ে খুঁজুন',
                    ),
                  ),
                ),

              if (widget.page != DoctorPage.alerts) ...[
                if (filtered.isEmpty)
                  Card(
                    child: ListTile(
                      title: Text(
                        _tr(
                          context,
                          'No matching referrals.',
                          'কোনো রেফারেল পাওয়া যায়নি।',
                        ),
                      ),
                    ),
                  ),
                for (final item in filtered) _caseCard(item),
              ],

              if (widget.page == DoctorPage.alerts) ...[
                _metric(
                  _tr(context, 'Unread alerts', 'অপঠিত অ্যালার্ট'),
                  alerts.where((e) => e['status'] == 'unread').length,
                  Icons.notifications_active_outlined,
                ),
                if (alerts.isEmpty)
                  Card(
                    child: ListTile(
                      title: Text(
                        _tr(
                          context,
                          'No accessible alerts.',
                          'অনুমোদিত অ্যালার্ট নেই।',
                        ),
                      ),
                    ),
                  ),
                for (final item in alerts) _alertCard(item),
              ],

              const SizedBox(height: 20),
              _notice(context),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================
// 3. CASE DETAILS AND DOCTOR REVIEW
// =====================================================

class DoctorCaseScreen extends StatefulWidget {
  const DoctorCaseScreen({super.key, required this.id, required this.service});

  final int id;
  final DoctorService service;

  @override
  State<DoctorCaseScreen> createState() => _DoctorCaseScreenState();
}

class _DoctorCaseScreenState extends State<DoctorCaseScreen> {
  final _note = TextEditingController();

  late Future<Map<String, dynamic>> _future;

  String _newStatus = 'reviewed';
  bool _busy = false;
  bool _uncertain = false;

  @override
  void initState() {
    super.initState();
    _future = widget.service.getCase(widget.id);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = widget.service.getCase(widget.id);
    });
  }

  Future<void> _review() async {
    if (_busy || _uncertain || _note.text.trim().isEmpty) return;

    final note = _note.text.trim();
    final status = _newStatus;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tr(ctx, 'Confirm review', 'পর্যালোচনা নিশ্চিত করুন')),
        content: Text(
          _tr(
            ctx,
            'Saving will claim an unassigned referral and publish '
                'your original note to the authorized patient and CHW. '
                'Use synthetic test notes only.',
            'সংরক্ষণ করলে অনির্ধারিত রেফারেল আপনার দায়িত্বে আসবে '
                'এবং অনুমোদিত রোগী ও স্বাস্থ্যকর্মী মূল নোট দেখতে পাবেন। '
                'শুধু পরীক্ষামূলক নোট ব্যবহার করুন।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(_tr(ctx, 'Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(_tr(ctx, 'Confirm', 'নিশ্চিত করুন')),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _busy) return;

    setState(() => _busy = true);

    try {
      await widget.service.review(id: widget.id, note: note, status: status);

      if (!mounted) return;

      _note.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(context, 'Review saved.', 'পর্যালোচনা সংরক্ষিত হয়েছে।'),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      final invalid =
          error is DioException && error.response?.statusCode == 400;

      setState(() => _uncertain = !invalid);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_error(context, error))));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _reload();
      }
    }
  }

  Future<void> _translation(int id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DoctorTranslationScreen(id: id, service: widget.service),
      ),
    );

    if (mounted) _reload();
  }

  Widget _content(Map<String, dynamic> data) {
    final patient = _map(data['patient']);
    final referral = _map(data['referral']);
    final risk = _map(data['risk_result']);
    final source = data['source_record'];
    final notes = data['doctor_notes'] as List;

    final completed = referral['status'] == 'completed';
    final emergency = risk['risk_level'] == 'Emergency';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _notice(context),

        _section(_tr(context, 'Patient Information', 'রোগীর তথ্য')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(_tr(context, 'Name', 'নাম'), patient['name']),
                _line(_tr(context, 'Patient ID', 'রোগীর আইডি'), patient['id']),
                _line(_tr(context, 'Age', 'বয়স'), patient['age']),
                _line(_tr(context, 'Gender', 'লিঙ্গ'), patient['gender']),
                _line(
                  _tr(context, 'Pregnancy status', 'গর্ভাবস্থার অবস্থা'),
                  patient['pregnancy_status'],
                ),
              ],
            ),
          ),
        ),

        _section(_tr(context, 'Recorded Risk Result', 'সংরক্ষিত ঝুঁকির ফলাফল')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _risk(context, risk['risk_level']),
                  style: TextStyle(
                    color: emergency ? Colors.red.shade800 : _green,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _line(
                  _tr(
                    context,
                    'Recorded score (not a percentage)',
                    'সংরক্ষিত স্কোর (শতাংশ নয়)',
                  ),
                  risk['risk_score'],
                ),
                _line(
                  _tr(context, 'Risk factors', 'ঝুঁকির কারণ'),
                  risk['main_reasons'],
                ),
                _line(
                  _tr(
                    context,
                    'Unvalidated engine output',
                    'যাচাইবিহীন ইঞ্জিনের ফলাফল',
                  ),
                  risk['recommendation'],
                ),
                _line(_tr(context, 'Engine', 'ইঞ্জিন'), risk['model_name']),
                if (emergency)
                  Text(
                    _tr(
                      context,
                      'Historical emergency classification. '
                          'Do not rely on this prototype for urgent care.',
                      'পূর্ববর্তী জরুরি অবস্থার রেকর্ড। '
                          'জরুরি চিকিৎসার জন্য এই অ্যাপের ওপর নির্ভর করবেন না।',
                    ),
                    style: TextStyle(color: Colors.red.shade900),
                  ),
              ],
            ),
          ),
        ),

        Card(
          child: ExpansionTile(
            title: Text(
              _tr(context, 'Source Assessment', 'মূল মূল্যায়নের তথ্য'),
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.all(16),
            children: [
              if (source is Map)
                for (final entry in source.entries)
                  _line(entry.key.toString().replaceAll('_', ' '), entry.value)
              else
                Text(
                  _tr(
                    context,
                    'Source record unavailable.',
                    'মূল রেকর্ড পাওয়া যায়নি।',
                  ),
                ),
            ],
          ),
        ),

        _section(_tr(context, 'Referral', 'রেফারেল')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line('ID', referral['id']),
                _line(_tr(context, 'Type', 'ধরন'), referral['referral_type']),
                _line(
                  _tr(context, 'Status', 'অবস্থা'),
                  _status(context, referral['status']),
                ),
              ],
            ),
          ),
        ),

        _section(_tr(context, 'Doctor Notes', 'চিকিৎসকের নোট')),

        if (notes.isEmpty)
          Text(_tr(context, 'No notes recorded.', 'কোনো নোট নেই।')),

        for (final raw in notes)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(_tr(context, 'Doctor', 'চিকিৎসক'), raw['doctor_name']),
                  _line(_tr(context, 'Original note', 'মূল নোট'), raw['note']),
                  if (raw['note_bn'] != null)
                    _line(
                      _tr(
                        context,
                        'Approved Bangla note',
                        'অনুমোদিত বাংলা নোট',
                      ),
                      raw['note_bn'],
                    ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _translation(raw['id'] as int),
                    icon: const Icon(Icons.translate),
                    label: Text(
                      _tr(
                        context,
                        'Manage Bangla Translation',
                        'বাংলা অনুবাদ পরিচালনা',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (!completed && !_uncertain) ...[
          _section(_tr(context, 'Submit Review', 'পর্যালোচনা জমা দিন')),
          TextField(
            controller: _note,
            enabled: !_busy,
            maxLines: 5,
            maxLength: 6000,
            decoration: InputDecoration(
              labelText: _tr(
                context,
                'Synthetic doctor note',
                'পরীক্ষামূলক চিকিৎসকের নোট',
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _newStatus,
            decoration: InputDecoration(
              labelText: _tr(context, 'Review status', 'পর্যালোচনার অবস্থা'),
            ),
            items: [
              DropdownMenuItem(
                value: 'reviewed',
                child: Text(_status(context, 'reviewed')),
              ),
              DropdownMenuItem(
                value: 'completed',
                child: Text(_status(context, 'completed')),
              ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _newStatus = value!),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _review,
            icon: const Icon(Icons.save_outlined),
            label: Text(_tr(context, 'Save Review', 'পর্যালোচনা সংরক্ষণ')),
          ),
        ],

        if (_uncertain)
          Text(
            _tr(
              context,
              'Review outcome uncertain. Check existing notes before retrying. '
                  'Return to the case list and reopen the case.',
              'সংরক্ষণ নিশ্চিত নয়। আবার জমা দেওয়ার আগে বিদ্যমান নোট '
                  'পরীক্ষা করুন। তালিকায় ফিরে রেফারেলটি পুনরায় খুলুন।',
            ),
          ),

        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: Text(_tr(context, 'Case Details', 'রেফারেলের বিস্তারিত')),
        actions: [
          IconButton(
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _failure(context, snapshot.error, _reload);
          }
          return _content(snapshot.data!);
        },
      ),
    ),
  );
}

// =====================================================
// 4. BANGLA TRANSLATION AND EXPLICIT APPROVAL
// =====================================================

class DoctorTranslationScreen extends StatefulWidget {
  const DoctorTranslationScreen({
    super.key,
    required this.id,
    required this.service,
  });

  final int id;
  final DoctorService service;

  @override
  State<DoctorTranslationScreen> createState() =>
      _DoctorTranslationScreenState();
}

class _DoctorTranslationScreenState extends State<DoctorTranslationScreen> {
  final _text = TextEditingController();
  late Future<Map<String, dynamic>> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final data = await widget.service.getTranslation(widget.id);

    if (mounted) {
      final translation = data['translation'];

      _text.text = translation is Map
          ? translation['translated_text']?.toString() ?? ''
          : '';
    }

    return data;
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _action(String action, String savedText) async {
    if (_busy) return;

    final text = _text.text.trim();

    if (action == 'save' && text.isEmpty) return;

    if (action != 'save') {
      if (text != savedText.trim()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tr(
                context,
                'Save the edited draft first.',
                'পরিবর্তিত খসড়া আগে সংরক্ষণ করুন।',
              ),
            ),
          ),
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            action == 'approve'
                ? _tr(
                    ctx,
                    'Approve Bangla translation?',
                    'বাংলা অনুবাদ অনুমোদন করবেন?',
                  )
                : _tr(ctx, 'Reject translation?', 'অনুবাদ প্রত্যাখ্যান করবেন?'),
          ),
          content: SingleChildScrollView(child: Text(savedText)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(_tr(ctx, 'Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(_tr(ctx, 'Confirm', 'নিশ্চিত করুন')),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true || _busy) return;
    }

    setState(() => _busy = true);

    try {
      if (action == 'save') {
        await widget.service.saveTranslation(widget.id, text);
      } else {
        await widget.service.decideTranslation(
          widget.id,
          approve: action == 'approve',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tr(context, 'Translation updated.', 'অনুবাদ আপডেট হয়েছে।'),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_error(context, error))));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _reload();
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: Text(_tr(context, 'Bangla Translation', 'বাংলা অনুবাদ')),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _failure(context, snapshot.error, _reload);
          }

          final data = snapshot.data!;
          final translation = data['translation'];

          final status = translation is Map ? translation['status'] : null;

          final savedText = translation is Map
              ? _value(translation['translated_text'])
              : '';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _section(
                _tr(context, 'Original Doctor Note', 'চিকিৎসকের মূল নোট'),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_value(data['original_note'])),
                ),
              ),

              _section(
                _tr(context, 'Manual Bangla Translation', 'বাংলা অনুবাদ'),
              ),

              Text(
                _tr(
                  context,
                  'Verify that the translation preserves the original meaning. '
                      'Saving a draft does not publish it. Saving an edited approved '
                      'translation removes its approval.',
                  'অনুবাদে মূল অর্থ ঠিক আছে কি না যাচাই করুন। '
                      'খসড়া প্রকাশিত হয় না। অনুমোদিত অনুবাদ পরিবর্তন করে '
                      'সংরক্ষণ করলে পুনরায় অনুমোদন প্রয়োজন।',
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _text,
                enabled: !_busy,
                maxLines: 6,
                maxLength: 6000,
                decoration: InputDecoration(
                  labelText: _tr(context, 'Bangla text', 'বাংলা লেখা'),
                ),
              ),

              Text(
                '${_tr(context, 'Status', 'অবস্থা')}: '
                '${_status(context, status)}',
              ),

              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: _busy ? null : () => _action('save', savedText),
                icon: const Icon(Icons.save_outlined),
                label: Text(_tr(context, 'Save Draft', 'খসড়া সংরক্ষণ')),
              ),

              if (status == 'draft') ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : () => _action('approve', savedText),
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(
                    _tr(context, 'Approve Translation', 'অনুবাদ অনুমোদন'),
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _action('reject', savedText),
                  child: Text(
                    _tr(context, 'Reject Draft', 'খসড়া প্রত্যাখ্যান'),
                  ),
                ),
              ],

              if (translation is Map &&
                  translation['is_current_approved'] == true)
                Card(
                  color: const Color(0xFFDCFCE7),
                  child: ListTile(
                    leading: const Icon(Icons.verified, color: _green),
                    title: Text(
                      _tr(
                        context,
                        'Approved translation available',
                        'অনুমোদিত অনুবাদ পাওয়া যাচ্ছে',
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
