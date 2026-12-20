import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'admin_service.dart';
import 'admin_create_doctor_screen.dart';
import 'admin_doctor_details_screen.dart';

class AdminLiveUsersScreen extends StatefulWidget {
  const AdminLiveUsersScreen({super.key});

  @override
  State<AdminLiveUsersScreen> createState() => _AdminLiveUsersScreenState();
}

class _AdminLiveUsersScreenState extends State<AdminLiveUsersScreen> {
  final AdminService _service = AdminService();

  late Future<List<AdminUser>> _future;

  String _search = '';
  String _role = 'all';
  String _status = 'all';

  bool _changing = false;

  static const _green = Color(0xFF15803D);

  @override
  void initState() {
    super.initState();
    _future = _service.getUsers();
  }

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  String _roleLabel(String role) {
    return switch (role) {
      'patient' => _tr('Patient', 'রোগী'),
      'chw' => _tr('CHW', 'স্বাস্থ্যকর্মী'),
      'doctor' => _tr('Doctor', 'চিকিৎসক'),
      'admin' => _tr('Admin', 'অ্যাডমিন'),
      _ => role,
    };
  }

  String _statusLabel(String status) {
    return switch (status) {
      'active' => _tr('Active', 'সক্রিয়'),
      'inactive' => _tr('Inactive', 'নিষ্ক্রিয়'),
      _ => status,
    };
  }

  String _errorMessage(Object? error) {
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
      'Request failed. Please try again.',
      'অনুরোধ ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
    );
  }

  Future<void> _reload() async {
    if (!mounted) return;

    final next = _service.getUsers();

    setState(() => _future = next);

    try {
      await next;
    } catch (_) {
      // FutureBuilder handles errors.
    }
  }

  Future<void> _updateStatus(AdminUser user) async {
    if (_changing || !(user.isPatient || user.isChw)) {
      return;
    }

    final active = !user.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          active
              ? _tr('Activate Account', 'অ্যাকাউন্ট সক্রিয় করুন')
              : _tr('Deactivate Account', 'অ্যাকাউন্ট নিষ্ক্রিয় করুন'),
        ),
        content: Text(
          '${user.name}\n${user.email}\n\n'
          '${_tr('Confirm this account status change?', 'অ্যাকাউন্টের অবস্থা পরিবর্তন নিশ্চিত করবেন?')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_tr('Confirm', 'নিশ্চিত করুন')),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _changing) {
      return;
    }

    setState(() => _changing = true);

    try {
      await _service.updateUserStatus(userId: user.id, active: active);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              'Account status updated successfully.',
              'অ্যাকাউন্টের অবস্থা সফলভাবে পরিবর্তন হয়েছে।',
            ),
          ),
        ),
      );

      await _reload();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    } finally {
      if (mounted) {
        setState(() => _changing = false);
      }
    }
  }

  Widget _userCard(AdminUser user) {
    final statusColor = user.isActive ? _green : Colors.orange.shade800;

    final canChange = user.isPatient || user.isChw;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFDCFCE7),
                  foregroundColor: _green,
                  child: Icon(
                    user.isDoctor
                        ? Icons.medical_services_outlined
                        : Icons.person_outline,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(user.email),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${user.id} | ${_roleLabel(user.role)}',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (user.phone != null && user.phone!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(user.phone!),
            ],

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  avatar: Icon(
                    user.isActive
                        ? Icons.check_circle_outline
                        : Icons.cancel_outlined,
                    color: statusColor,
                    size: 18,
                  ),
                  label: Text(
                    _statusLabel(user.status),
                    style: TextStyle(color: statusColor),
                  ),
                ),

                if (canChange)
                  OutlinedButton(
                    onPressed: _changing ? null : () => _updateStatus(user),
                    child: Text(
                      user.isActive
                          ? _tr('Deactivate', 'নিষ্ক্রিয় করুন')
                          : _tr('Activate', 'সক্রিয় করুন'),
                    ),
                  ),

                if (user.isDoctor)
                  OutlinedButton.icon(
                    onPressed: _changing
                        ? null
                        : () async {
                            await Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => AdminDoctorDetailsScreen(
                                  userId: user.id,
                                  service: _service,
                                ),
                              ),
                            );

                            if (mounted) {
                              await _reload();
                            }
                          },
                    icon: const Icon(Icons.verified_user_outlined),
                    label: Text(_tr('View Credentials', 'পেশাগত তথ্য দেখুন')),
                  ),

                if (user.role == 'admin')
                  Text(_tr('Protected account', 'সুরক্ষিত অ্যাকাউন্ট')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsers(List<AdminUser> users) {
    final query = _search.trim().toLowerCase();

    final filtered = users.where((user) {
      final matchesSearch =
          user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query);

      final matchesRole = _role == 'all' || user.role == _role;

      final matchesStatus = _status == 'all' || user.status == _status;

      return matchesSearch && matchesRole && matchesStatus;
    }).toList();

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${_tr('Showing', 'দেখানো হচ্ছে')} '
            '${filtered.length} / ${users.length}',
          ),
          const SizedBox(height: 12),

          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  _tr(
                    'No matching users found.',
                    'কোনো ব্যবহারকারী পাওয়া যায়নি।',
                  ),
                ),
              ),
            ),

          for (final user in filtered) _userCard(user),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.manage_accounts_outlined,
                    color: _green,
                    size: 32,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _tr('User Management', 'ব্যবহারকারী ব্যবস্থাপনা'),
                      style: const TextStyle(
                        fontSize: 23,
                        color: _green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _changing ? null : _reload,
                    icon: const Icon(Icons.refresh),
                    tooltip: _tr('Refresh', 'রিফ্রেশ করুন'),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _changing
                      ? null
                      : () async {
                          final created = await Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute<bool>(
                                  builder: (_) => AdminCreateDoctorScreen(
                                    service: _service,
                                  ),
                                ),
                              );

                          if (!mounted) return;

                          await _reload();

                          if (!mounted || !context.mounted || created != true) {
                            return;
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _tr(
                                  'Doctor account created successfully.',
                                  'চিকিৎসকের অ্যাকাউন্ট সফলভাবে তৈরি হয়েছে।',
                                ),
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(
                    _tr(
                      'Create Doctor Account',
                      'চিকিৎসকের অ্যাকাউন্ট তৈরি করুন',
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                onChanged: (value) {
                  setState(() => _search = value);
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: _tr(
                    'Search name or email',
                    'নাম বা ইমেইল দিয়ে খুঁজুন',
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _role,
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(_tr('All Roles', 'সকল ভূমিকা')),
                        ),
                        for (final role in [
                          'patient',
                          'chw',
                          'doctor',
                          'admin',
                        ])
                          DropdownMenuItem(
                            value: role,
                            child: Text(_roleLabel(role)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _role = value);
                        }
                      },
                    ),
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _status,
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(_tr('All Status', 'সকল অবস্থা')),
                        ),
                        for (final status in ['active', 'inactive'])
                          DropdownMenuItem(
                            value: status,
                            child: Text(_statusLabel(status)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _status = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (_changing) const LinearProgressIndicator(),

        Expanded(
          child: FutureBuilder<List<AdminUser>>(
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
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage(snapshot.error),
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

              return _buildUsers(snapshot.data!);
            },
          ),
        ),
      ],
    );
  }
}
