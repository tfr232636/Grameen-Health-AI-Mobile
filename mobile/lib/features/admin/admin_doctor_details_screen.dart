import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'admin_service.dart';

class AdminDoctorDetailsScreen extends StatefulWidget {
  const AdminDoctorDetailsScreen({
    super.key,
    required this.userId,
    required this.service,
  });

  final int userId;
  final AdminService service;

  @override
  State<AdminDoctorDetailsScreen> createState() =>
      _AdminDoctorDetailsScreenState();
}

class _AdminDoctorDetailsScreenState extends State<AdminDoctorDetailsScreen> {
  static const _green = Color(0xFF15803D);

  late Future<AdminDoctorDetails> _future;

  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = widget.service.getDoctorCredentials(widget.userId);
  }

  String _tr(String en, String bn) {
    return Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  }

  String _status(String? status) {
    return switch (status) {
      'active' => _tr('Active', 'সক্রিয়'),
      'inactive' => _tr('Inactive', 'নিষ্ক্রিয়'),
      'pending' => _tr('Pending', 'অপেক্ষমাণ'),
      'verified' => _tr('Verified', 'যাচাইকৃত'),
      'rejected' => _tr('Rejected', 'প্রত্যাখ্যাত'),
      _ => status ?? _tr('Unavailable', 'পাওয়া যায়নি'),
    };
  }

  String _error(Object? error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 401:
          return _tr(
            'Session expired. Please log in again.',
            'সেশনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।',
          );
        case 403:
          return _tr(
            'Administrator permission required.',
            'অ্যাডমিন অনুমতি প্রয়োজন।',
          );
        case 400:
          return _tr(
            'The requested change was rejected by the server.',
            'সার্ভার পরিবর্তনের অনুরোধ গ্রহণ করেনি।',
          );
      }
    }

    return _tr(
      'Request failed. Please refresh and try again.',
      'অনুরোধ ব্যর্থ হয়েছে। রিফ্রেশ করে আবার চেষ্টা করুন।',
    );
  }

  void _refresh() {
    if (!mounted || _busy) return;

    setState(() {
      _future = widget.service.getDoctorCredentials(widget.userId);
    });
  }

  Future<void> _perform({
    required String title,
    required String message,
    required Future<void> Function() action,
  }) async {
    if (_busy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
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

    if (!mounted || confirmed != true || _busy) return;

    setState(() => _busy = true);

    try {
      await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              'Doctor information updated successfully.',
              'চিকিৎসকের তথ্য সফলভাবে পরিবর্তন হয়েছে।',
            ),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_error(error))));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _future = widget.service.getDoctorCredentials(widget.userId);
        });
      }
    }
  }

  Future<void> _verify(AdminDoctorDetails details, bool approved) async {
    if (!details.hasProfile || details.doctor.isActive || _busy) {
      return;
    }

    await _perform(
      title: approved
          ? _tr('Verify Doctor', 'চিকিৎসক যাচাই করুন')
          : _tr('Reject Doctor', 'চিকিৎসক প্রত্যাখ্যান করুন'),
      message: approved
          ? _tr(
              'Confirm only after independently checking '
                  'the BMDC registration and professional credentials.',
              'BMDC নিবন্ধন ও পেশাগত তথ্য স্বাধীনভাবে '
                  'যাচাই করার পরেই নিশ্চিত করুন।',
            )
          : _tr(
              'Confirm rejection of these credentials.',
              'এই পেশাগত তথ্য প্রত্যাখ্যান নিশ্চিত করুন।',
            ),
      action: () => widget.service.verifyDoctor(
        userId: details.doctor.id,
        approved: approved,
      ),
    );
  }

  Future<void> _changeAccountStatus(
    AdminDoctorDetails details,
    bool active,
  ) async {
    if (_busy) return;

    if (active && (!details.hasProfile || !details.isVerified)) {
      return;
    }

    await _perform(
      title: active
          ? _tr('Activate Account', 'অ্যাকাউন্ট সক্রিয় করুন')
          : _tr('Deactivate Account', 'অ্যাকাউন্ট নিষ্ক্রিয় করুন'),
      message: active
          ? _tr(
              'Allow this verified doctor to log in?',
              'যাচাইকৃত চিকিৎসককে লগইন করার অনুমতি দেবেন?',
            )
          : _tr(
              'Disable this doctor account?',
              'চিকিৎসকের অ্যাকাউন্ট নিষ্ক্রিয় করবেন?',
            ),
      action: () async {
        await widget.service.updateUserStatus(
          userId: details.doctor.id,
          active: active,
        );
      },
    );
  }

  Widget _field(String label, String? value) {
    return ListTile(
      title: Text(label),
      subtitle: Text(
        value == null || value.isEmpty ? '—' : value,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildDetails(AdminDoctorDetails details) {
    final doctor = details.doctor;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: Color(0xFFDCFCE7),
                  child: Icon(
                    Icons.medical_services_outlined,
                    color: _green,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  doctor.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(doctor.email),
                const SizedBox(height: 8),
                Text('Doctor ID: ${doctor.id}'),
                const SizedBox(height: 8),
                Chip(label: Text(_status(doctor.status))),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        Text(
          _tr('Professional Credentials', 'পেশাগত তথ্য'),
          style: const TextStyle(
            color: _green,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        Card(
          child: Column(
            children: [
              _field(
                _tr('BMDC Registration Number', 'BMDC নিবন্ধন নম্বর'),
                details.bmdcRegistrationNumber,
              ),
              const Divider(height: 1),
              _field(
                _tr('Specialization', 'বিশেষজ্ঞ ক্ষেত্র'),
                details.specialization,
              ),
              const Divider(height: 1),
              _field(
                _tr('Verification Status', 'যাচাইকরণ অবস্থা'),
                _status(details.verificationStatus),
              ),
              const Divider(height: 1),
              _field(
                _tr('Verified By (Admin ID)', 'যাচাইকারী অ্যাডমিন আইডি'),
                details.verifiedBy?.toString(),
              ),
              const Divider(height: 1),
              _field(
                _tr('Verified At', 'যাচাইকরণের সময়'),
                details.verifiedAt?.toLocal().toString(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (!details.hasProfile)
          Text(
            _tr(
              'Doctor profile is missing. Activation is blocked.',
              'চিকিৎসকের প্রোফাইল নেই। অ্যাকাউন্ট সক্রিয় করা যাবে না।',
            ),
            style: const TextStyle(color: Colors.red),
          ),

        if (_busy) const LinearProgressIndicator(),

        if (details.hasProfile && !doctor.isActive && !details.isVerified) ...[
          FilledButton.icon(
            onPressed: _busy ? null : () => _verify(details, true),
            icon: const Icon(Icons.verified_user_outlined),
            label: Text(_tr('Verify Doctor', 'চিকিৎসক যাচাই করুন')),
          ),
        ],

        if (details.hasProfile && !doctor.isActive && !details.isRejected)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _verify(details, false),
            icon: const Icon(Icons.cancel_outlined),
            label: Text(_tr('Reject Doctor', 'চিকিৎসক প্রত্যাখ্যান করুন')),
          ),

        if (details.hasProfile && details.isVerified && !doctor.isActive)
          FilledButton.icon(
            onPressed: _busy ? null : () => _changeAccountStatus(details, true),
            icon: const Icon(Icons.check_circle_outline),
            label: Text(_tr('Activate Account', 'অ্যাকাউন্ট সক্রিয় করুন')),
          ),

        if (doctor.isActive)
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _changeAccountStatus(details, false),
            icon: const Icon(Icons.person_off_outlined),
            label: Text(_tr('Deactivate Account', 'অ্যাকাউন্ট নিষ্ক্রিয় করুন')),
          ),

        const SizedBox(height: 16),

        Text(
          _tr(
            'Verification requires a manual credential check. '
                'This app does not automatically verify BMDC registration.',
            'যাচাইকরণের জন্য পেশাগত তথ্য সরাসরি পরীক্ষা করতে হবে। '
                'এই অ্যাপ স্বয়ংক্রিয়ভাবে BMDC নিবন্ধন যাচাই করে না।',
          ),
          style: TextStyle(color: Colors.grey.shade700),
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tr('Doctor Details', 'চিকিৎসকের বিবরণ')),
        actions: [
          IconButton(
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<AdminDoctorDetails>(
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
                    Text(_error(snapshot.error), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _refresh,
                      child: Text(_tr('Try Again', 'আবার চেষ্টা করুন')),
                    ),
                  ],
                ),
              ),
            );
          }

          return _buildDetails(snapshot.data!);
        },
      ),
    );
  }
}
