import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'admin_service.dart';

class AdminLiveDashboard extends StatefulWidget {
  const AdminLiveDashboard({super.key, this.service});

  final AdminService? service;

  @override
  State<AdminLiveDashboard> createState() => _AdminLiveDashboardState();
}

class _AdminLiveDashboardState extends State<AdminLiveDashboard> {
  static const _green = Color(0xFF15803D);

  late final AdminService _service;
  late Future<AdminDashboardStats> _future;

  @override
  void initState() {
    super.initState();

    _service = widget.service ?? AdminService();
    _future = _load();
  }

  Future<AdminDashboardStats> _load() async {
    final stats = await _service.getDashboardStats();

    // Validate statistics before rendering.

    for (final key in [
      'total_users',
      'total_patients',
      'total_chws',
      'total_doctors',
      'active_users',
      'inactive_users',
      'inactive_chws',
      'pending_doctor_verifications',
      'verified_doctors',
      'rejected_doctors',
      'verified_inactive_doctors',
      'doctors_without_profile',
    ]) {
      stats.count(key);
    }

    return stats;
  }

  Future<void> _reload() async {
    if (!mounted) return;

    final next = _load();

    setState(() {
      _future = next;
    });

    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error.
    }
  }

  String _tr(BuildContext context, String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  String _errorMessage(BuildContext context, Object? error) {
    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 401) {
        return _tr(
          context,
          'Session expired. Please log in again.',
          'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।',
        );
      }

      if (status == 403) {
        return _tr(
          context,
          'Administrator access required.',
          'অ্যাডমিন অনুমতি প্রয়োজন।',
        );
      }
    }

    if (error is StateError) {
      return _tr(
        context,
        'Please log in again.',
        'অনুগ্রহ করে আবার লগইন করুন।',
      );
    }

    return _tr(
      context,
      'Unable to load dashboard. Please try again.',
      'ড্যাশবোর্ড লোড করা যায়নি। আবার চেষ্টা করুন।',
    );
  }

  Widget _statCard(
    BuildContext context, {
    required String label,
    required int value,
    required IconData icon,
    Color color = _green,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 27),
            const SizedBox(height: 12),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _detailRow(String label, int value, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: _green),
      title: Text(label),
      trailing: Text(
        '$value',
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildStats(BuildContext context, AdminDashboardStats stats) {
    final cards = <Widget>[
      _statCard(
        context,
        label: _tr(context, 'Total Users', 'মোট ব্যবহারকারী'),
        value: stats.totalUsers,
        icon: Icons.groups_outlined,
      ),
      _statCard(
        context,
        label: _tr(context, 'Total Patients', 'মোট রোগী'),
        value: stats.totalPatients,
        icon: Icons.personal_injury_outlined,
      ),
      _statCard(
        context,
        label: _tr(context, 'Total CHWs', 'মোট স্বাস্থ্যকর্মী'),
        value: stats.totalChws,
        icon: Icons.volunteer_activism_outlined,
      ),
      _statCard(
        context,
        label: _tr(context, 'Total Doctors', 'মোট চিকিৎসক'),
        value: stats.totalDoctors,
        icon: Icons.medical_services_outlined,
      ),
      _statCard(
        context,
        label: _tr(context, 'Active Accounts', 'সক্রিয় অ্যাকাউন্ট'),
        value: stats.activeUsers,
        icon: Icons.verified_user_outlined,
      ),
      _statCard(
        context,
        label: _tr(context, 'Inactive Accounts', 'নিষ্ক্রিয় অ্যাকাউন্ট'),
        value: stats.inactiveUsers,
        icon: Icons.person_off_outlined,
        color: Colors.orange.shade800,
      ),
    ];

    return RefreshIndicator(
      onRefresh: _reload,
      color: _green,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(
                Icons.admin_panel_settings_outlined,
                size: 36,
                color: _green,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _tr(context, 'Admin Dashboard', 'অ্যাডমিন ড্যাশবোর্ড'),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold, color: _green),
                ),
              ),
              IconButton(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                tooltip: _tr(context, 'Refresh', 'রিফ্রেশ করুন'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _tr(
              context,
              'Live account statistics',
              'ব্যবহারকারীদের বর্তমান পরিসংখ্যান',
            ),
          ),
          const SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 700 ? 3 : 2;

              const gap = 12.0;

              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final card in cards) SizedBox(width: width, child: card),
                ],
              );
            },
          ),

          _sectionTitle(
            context,
            _tr(context, 'Account Overview', 'অ্যাকাউন্টের বিবরণ'),
          ),

          Card(
            child: Column(
              children: [
                _detailRow(
                  _tr(context, 'Inactive CHWs', 'নিষ্ক্রিয় স্বাস্থ্যকর্মী'),
                  stats.inactiveChws,
                  Icons.person_off_outlined,
                ),
                const Divider(height: 1),
                _detailRow(
                  _tr(
                    context,
                    'Pending Doctor Verification',
                    'যাচাইয়ের অপেক্ষায় চিকিৎসক',
                  ),
                  stats.pendingDoctorVerifications,
                  Icons.pending_actions_outlined,
                ),
                const Divider(height: 1),
                _detailRow(
                  _tr(context, 'Verified Doctors', 'যাচাইকৃত চিকিৎসক'),
                  stats.verifiedDoctors,
                  Icons.verified_outlined,
                ),
                const Divider(height: 1),
                _detailRow(
                  _tr(context, 'Rejected Doctors', 'প্রত্যাখ্যাত চিকিৎসক'),
                  stats.rejectedDoctors,
                  Icons.cancel_outlined,
                ),
                const Divider(height: 1),
                _detailRow(
                  _tr(
                    context,
                    'Verified but Inactive Doctors',
                    'যাচাইকৃত কিন্তু নিষ্ক্রিয় চিকিৎসক',
                  ),
                  stats.verifiedInactiveDoctors,
                  Icons.lock_outline,
                ),
                const Divider(height: 1),
                _detailRow(
                  _tr(
                    context,
                    'Doctors Without Profile',
                    'প্রোফাইলবিহীন চিকিৎসক',
                  ),
                  stats.doctorsWithoutProfile,
                  Icons.warning_amber_outlined,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.storage_outlined, color: _green, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _tr(
                    context,
                    'Statistics retrieved from the server database.',
                    'পরিসংখ্যান সার্ভারের ডেটাবেজ থেকে নেওয়া হয়েছে।',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AdminDashboardStats>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: _green),
                const SizedBox(height: 16),
                Text(
                  _tr(
                    context,
                    'Loading dashboard...',
                    'ড্যাশবোর্ড লোড হচ্ছে...',
                  ),
                ),
              ],
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage(context, snapshot.error),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: Text(_tr(context, 'Try Again', 'আবার চেষ্টা করুন')),
                  ),
                ],
              ),
            ),
          );
        }

        return _buildStats(context, snapshot.data!);
      },
    );
  }
}
