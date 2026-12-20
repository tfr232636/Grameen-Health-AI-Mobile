import 'package:flutter/material.dart';

enum UserRole { patient, chw, doctor, admin }

enum RiskLevel { low, moderate, high, emergency }

extension RoleLabel on UserRole {
  String get title => switch (this) {
        UserRole.patient => 'Patient',
        UserRole.chw => 'Community Health Worker',
        UserRole.doctor => 'Doctor',
        UserRole.admin => 'Admin',
      };
}

extension RiskLabel on RiskLevel {
  String get title => switch (this) {
        RiskLevel.low => 'Low Risk',
        RiskLevel.moderate => 'Moderate Risk',
        RiskLevel.high => 'High Risk',
        RiskLevel.emergency => 'Emergency',
      };
  Color get foreground => switch (this) {
        RiskLevel.low => const Color(0xFF15803D),
        RiskLevel.moderate => const Color(0xFF946500),
        RiskLevel.high => const Color(0xFFB95314),
        RiskLevel.emergency => const Color(0xFFB42334),
      };
  Color get background => switch (this) {
        RiskLevel.low => const Color(0xFFE7F7EA),
        RiskLevel.moderate => const Color(0xFFFFF5D4),
        RiskLevel.high => const Color(0xFFFFF0DF),
        RiskLevel.emergency => const Color(0xFFFFEBEE),
      };
}

class PatientRecord {
  const PatientRecord({required this.name, required this.age, required this.gender,
    required this.village, required this.pregnant, this.phone = '',
    this.union = '', this.upazila = '', this.district = '', this.emergencyContact = ''});
  final String name;
  final int age;
  final String gender;
  final String village;
  final bool pregnant;
  final String phone;
  final String union;
  final String upazila;
  final String district;
  final String emergencyContact;
}

class ReferralRecord {
  const ReferralRecord({required this.patient, required this.type,
    required this.level, required this.description});
  final String patient;
  final String type;
  final RiskLevel level;
  final String description;
}

class AppPalette {
  static const primary = Color(0xFF15803D);
  static const navy = Color(0xFF166534);
  static const canvas = Color(0xFFF8FAF9);
  static const muted = Color(0xFF64748B);
}

ThemeData grameenTheme() {
  const blue = AppPalette.primary;
  final scheme = ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.light);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppPalette.canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppPalette.navy,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE3EAF2))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.w800, color: AppPalette.navy))),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
    ]),
  );
}

class RiskBadge extends StatelessWidget {
  const RiskBadge(this.level, {super.key});
  final RiskLevel level;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: level.background, borderRadius: BorderRadius.circular(9)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.circle, size: 8, color: level.foreground),
      const SizedBox(width: 5),
      Text(level.title, style: TextStyle(color: level.foreground,
        fontSize: 11, fontWeight: FontWeight.w800)),
    ]),
  );
}

class InfoNotice extends StatelessWidget {
  const InfoNotice(this.text, {super.key, this.emergency = false});
  final String text;
  final bool emergency;
  @override
  Widget build(BuildContext context) {
    final fg = emergency
    ? const Color(0xFFA7253D)
    : AppPalette.navy;

final bg = emergency
    ? const Color(0xFFFFEBEE)
    : const Color(0xFFDCFCE7);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(emergency ? Icons.warning_amber_rounded : Icons.info_outline, color: fg),
        const SizedBox(width: 9),
        Expanded(child: Text(text, style: TextStyle(color: fg, fontSize: 12, height: 1.5))),
      ]),
    );
  }
}

class ActionTile extends StatelessWidget {
  const ActionTile({super.key, required this.title, required this.subtitle,
    required this.icon, required this.onTap, this.tint = AppPalette.primary});
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color tint;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 42, height: 42,
            decoration: BoxDecoration(color: tint.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: tint)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: AppPalette.muted)),
        ]))),
  );
}

class MetricTile extends StatelessWidget {
  const MetricTile(this.value, this.label, {super.key, this.color = AppPalette.primary});
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(child: Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppPalette.muted)),
      ]))),
  );
}

class FormSection extends StatelessWidget {
  const FormSection(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800,
      color: AppPalette.navy, fontSize: 15)),
  );
}

void showDemoNotice(BuildContext context, [String? message]) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message ?? 'Demo only â€” no data was sent to the Django backend.'),
    behavior: SnackBarBehavior.floating,
  ));
}