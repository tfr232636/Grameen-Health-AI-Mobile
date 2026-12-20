import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'admin_service.dart';

class AdminLiveReportsScreen extends StatefulWidget {
  const AdminLiveReportsScreen({super.key});

  @override
  State<AdminLiveReportsScreen> createState() => _AdminLiveReportsScreenState();
}

class _AdminLiveReportsScreenState extends State<AdminLiveReportsScreen> {
  final AdminService _service = AdminService();

  late Future<AdminDashboardStats> _future;

  static const _green = Color(0xFF15803D);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<AdminDashboardStats> _load() async {
    final stats = await _service.getDashboardStats();

    for (final key in const [
      'total_users',
      'active_users',
      'inactive_users',
      'total_patients',
      'active_patients',
      'inactive_patients',
      'total_chws',
      'active_chws',
      'inactive_chws',
      'total_doctors',
      'active_doctors',
      'inactive_doctors',
      'total_admins',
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

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  Future<void> _reload() async {
    if (!mounted) return;

    final next = _load();

    setState(() => _future = next);

    try {
      await next;
    } catch (_) {
      // FutureBuilder displays request errors.
    }
  }

  String _error(Object? error) {
    if (error is DioException) {
      if (error.response?.statusCode == 401) {
        return _tr(
          'Session expired. Please log in again.',
          'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।',
        );
      }

      if (error.response?.statusCode == 403) {
        return _tr(
          'Administrator permission required.',
          'অ্যাডমিন অনুমতি প্রয়োজন।',
        );
      }
    }

    return _tr(
      'Unable to load reports. Please try again.',
      'রিপোর্ট লোড করা যায়নি। আবার চেষ্টা করুন।',
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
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

  Widget _metric(String label, int value, {Color color = _green}) {
    return ListTile(
      title: Text(label),
      trailing: Text(
        '$value',
        style: TextStyle(
          fontSize: 22,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _roleReport({
    required String title,
    required IconData icon,
    required int total,
    required int active,
    required int inactive,
  }) {
    final progress = total == 0
        ? 0.0
        : (active / total).clamp(0.0, 1.0).toDouble();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: _green, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$total',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                color: _green,
                backgroundColor: Colors.orange.shade100,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                Text(
                  '${_tr('Active', 'সক্রিয়')}: $active',
                  style: const TextStyle(color: _green),
                ),
                Text(
                  '${_tr('Inactive', 'নিষ্ক্রিয়')}: $inactive',
                  style: TextStyle(color: Colors.orange.shade800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReports(AdminDashboardStats stats) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart, color: _green, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _tr('Reports & Statistics', 'রিপোর্ট ও পরিসংখ্যান'),
                  style: const TextStyle(
                    fontSize: 23,
                    color: _green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                tooltip: _tr('Refresh', 'রিফ্রেশ করুন'),
              ),
            ],
          ),

          _section(_tr('Account Summary', 'অ্যাকাউন্টের সারাংশ')),

          Card(
            child: Column(
              children: [
                _metric(
                  _tr('Total Users', 'মোট ব্যবহারকারী'),
                  stats.totalUsers,
                ),
                const Divider(height: 1),
                _metric(
                  _tr('Active Accounts', 'সক্রিয় অ্যাকাউন্ট'),
                  stats.activeUsers,
                ),
                const Divider(height: 1),
                _metric(
                  _tr('Inactive Accounts', 'নিষ্ক্রিয় অ্যাকাউন্ট'),
                  stats.inactiveUsers,
                  color: Colors.orange.shade800,
                ),
                const Divider(height: 1),
                _metric(_tr('Total Admins', 'মোট অ্যাডমিন'), stats.totalAdmins),
              ],
            ),
          ),

          _section(_tr('Role Distribution', 'ভূমিকা অনুযায়ী পরিসংখ্যান')),

          _roleReport(
            title: _tr('Patients', 'রোগী'),
            icon: Icons.personal_injury_outlined,
            total: stats.totalPatients,
            active: stats.activePatients,
            inactive: stats.inactivePatients,
          ),

          _roleReport(
            title: _tr('Community Health Workers', 'স্বাস্থ্যকর্মী'),
            icon: Icons.volunteer_activism_outlined,
            total: stats.totalChws,
            active: stats.activeChws,
            inactive: stats.inactiveChws,
          ),

          _roleReport(
            title: _tr('Doctors', 'চিকিৎসক'),
            icon: Icons.medical_services_outlined,
            total: stats.totalDoctors,
            active: stats.activeDoctors,
            inactive: stats.inactiveDoctors,
          ),

          _section(
            _tr('Doctor Verification Report', 'চিকিৎসক যাচাইকরণ রিপোর্ট'),
          ),

          Card(
            child: Column(
              children: [
                _metric(
                  _tr('Pending Verification', 'যাচাইয়ের অপেক্ষায়'),
                  stats.pendingDoctorVerifications,
                  color: Colors.orange.shade800,
                ),
                const Divider(height: 1),
                _metric(
                  _tr('Verified Doctors', 'যাচাইকৃত চিকিৎসক'),
                  stats.verifiedDoctors,
                ),
                const Divider(height: 1),
                _metric(
                  _tr('Rejected Doctors', 'প্রত্যাখ্যাত চিকিৎসক'),
                  stats.rejectedDoctors,
                  color: Colors.red.shade700,
                ),
                const Divider(height: 1),
                _metric(
                  _tr('Verified but Inactive', 'যাচাইকৃত কিন্তু নিষ্ক্রিয়'),
                  stats.verifiedInactiveDoctors,
                ),
                const Divider(height: 1),
                _metric(
                  _tr('Missing Profiles', 'প্রোফাইল অনুপস্থিত'),
                  stats.doctorsWithoutProfile,
                  color: Colors.orange.shade800,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Card(
            color: const Color(0xFFDCFCE7),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _tr(
                  'Account statistics are retrieved from the '
                      'server database. Clinical reports will be '
                      'available after medical API integration.',
                  'অ্যাকাউন্টের পরিসংখ্যান সার্ভারের ডেটাবেজ থেকে '
                      'নেওয়া হয়েছে। মেডিকেল API সংযোগের পর '
                      'ক্লিনিক্যাল রিপোর্ট পাওয়া যাবে।',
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
    return FutureBuilder<AdminDashboardStats>(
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
                  const SizedBox(height: 16),
                  Text(_error(snapshot.error), textAlign: TextAlign.center),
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

        return _buildReports(snapshot.data!);
      },
    );
  }
}
