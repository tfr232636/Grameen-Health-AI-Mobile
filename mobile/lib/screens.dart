import 'package:flutter/material.dart';
import 'design.dart';

const _gap = SizedBox(height: 14);
const _smallGap = SizedBox(height: 8);

class DemoLoginScreen extends StatefulWidget {
  const DemoLoginScreen({super.key, required this.onRoleSelected});
  final ValueChanged<UserRole> onRoleSelected;
  @override
  State<DemoLoginScreen> createState() => _DemoLoginScreenState();
}

class _DemoLoginScreenState extends State<DemoLoginScreen> {
  UserRole _role = UserRole.chw;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 36),
          Center(child: Container(width: 74, height: 74,
            decoration: BoxDecoration(color: AppPalette.primary,
              borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.local_hospital_outlined, color: Colors.white, size: 38))),
          const SizedBox(height: 18),
          const Text('Grameen Health AI', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900,
              color: AppPalette.navy)),
          const SizedBox(height: 4),
          const Text('RuralCare • Flutter Mobile', textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.muted)),
          const SizedBox(height: 28),
          const InfoNotice('UI preview only. This screen does not authenticate users. '
            'Your Django JWT login will be integrated in the next development phase.'),
          const SizedBox(height: 22),
          const Text('Select preview role', style: TextStyle(fontWeight: FontWeight.w800)),
          _smallGap,
          Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(child: DropdownButton<UserRole>(
              isExpanded: true,
              value: _role,
              items: [for (final r in UserRole.values)
                DropdownMenuItem(value: r, child: Text(r.title))],
              onChanged: (value) { if (value != null) setState(() => _role = value); },
            )))),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: () => widget.onRoleSelected(_role),
            icon: const Icon(Icons.arrow_forward), label: const Text('Preview dashboard')),
          const SizedBox(height: 20),
          const Text('No password, patient information or clinical results are '
            'transmitted or stored. Demo data resets when the app restarts.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.muted, fontSize: 12, height: 1.6)),
        ])),
    ))),
  );
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.role,
    required this.onGeneral, required this.onMaternal, required this.onPatients,
    required this.onAlerts, required this.onAddPatient, required this.onCases,
    required this.onReports});
  final UserRole role;
  final VoidCallback onGeneral, onMaternal, onPatients, onAlerts;
  final VoidCallback onAddPatient, onCases, onReports;

  @override
  Widget build(BuildContext context) {
    final headline = switch (role) {
      UserRole.patient => 'আসসালামু আলাইকুম!',
      UserRole.chw => 'শুভ সকাল, স্বাস্থ্যকর্মী',
      UserRole.doctor => 'স্বাগতম, Doctor',
      UserRole.admin => 'System overview',
    };
    final subtitle = switch (role) {
      UserRole.patient => 'আপনার স্বাস্থ্য ও পূর্বের ফলাফল এক জায়গায়।',
      UserRole.chw => 'আজকের রোগী এবং follow-up এখানে দেখুন।',
      UserRole.doctor => 'Referral ও review করার জন্য প্রাপ্ত case।',
      UserRole.admin => 'User, patient, case ও alert-এর সারাংশ।',
    };
    final heroTitle = switch (role) {
      UserRole.patient => 'আপনার স্বাস্থ্য,\nআমাদের অগ্রাধিকার',
      UserRole.chw => 'নতুন রোগী\nরেজিস্টার করুন',
      UserRole.doctor => 'জরুরি case\nআগে দেখুন',
      UserRole.admin => 'সেবার অগ্রগতি\nএক নজরে',
    };
    final heroAction = switch (role) {
      UserRole.patient => onGeneral,
      UserRole.chw => onAddPatient,
      UserRole.doctor => onCases,
      UserRole.admin => onReports,
    };
    return ListView(padding: const EdgeInsets.all(18), children: [
      Text(role.title.toUpperCase(), style: const TextStyle(
        fontWeight: FontWeight.w800, fontSize: 11,
        letterSpacing: 1.1, color: AppPalette.primary)),
      const SizedBox(height: 5),
      Text(headline, style: const TextStyle(color: AppPalette.navy,
        fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5),
      Text(subtitle, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [Color(0xFF194DA7), Color(0xFF357FF2)])),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('GRAMEEN HEALTH AI', style: TextStyle(color: Color(0xFFCEDEFF),
            fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 12),
          Text(heroTitle, style: const TextStyle(fontSize: 24,
            color: Colors.white, fontWeight: FontWeight.w900, height: 1.3)),
          const SizedBox(height: 13),
          FilledButton.tonalIcon(onPressed: heroAction,
            icon: const Icon(Icons.arrow_forward),
            label: Text(switch (role) {
              UserRole.patient => 'লক্ষণ জানান',
              UserRole.chw => 'Add patient',
              UserRole.doctor => 'View cases',
              UserRole.admin => 'View reports',
            }),
            style: FilledButton.styleFrom(backgroundColor: Colors.white,
              foregroundColor: AppPalette.primary)),
        ]),
      ),
      if (role != UserRole.patient) ...[
        const SizedBox(height: 15),
        Row(children: switch (role) {
          UserRole.chw => const [MetricTile('12', 'Patients'), SizedBox(width: 7),
            MetricTile('03', 'High Risk', color: Color(0xFFB95314)), SizedBox(width: 7),
            MetricTile('02', 'Alerts', color: Color(0xFFB42334))],
          UserRole.doctor => const [MetricTile('18', 'Referrals'), SizedBox(width: 7),
            MetricTile('09', 'Pending'), SizedBox(width: 7),
            MetricTile('03', 'Emergency', color: Color(0xFFB42334))],
          _ => const [MetricTile('120', 'Users'), SizedBox(width: 7),
            MetricTile('300', 'Patients'), SizedBox(width: 7),
            MetricTile('35', 'High Risk', color: Color(0xFFB95314))],
        }),
      ],
      const SectionTitle('Quick actions'),
      GridView.count(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10,
        childAspectRatio: 1.15,
        children: switch (role) {
          UserRole.patient => [
            ActionTile(title: 'General triage', subtitle: 'লক্ষণ জানান',
              icon: Icons.monitor_heart_outlined, onTap: onGeneral),
            ActionTile(title: 'Maternal risk', subtitle: 'গর্ভবতী মায়ের জন্য',
              icon: Icons.favorite_outline, tint: const Color(0xFFCB4E79),
              onTap: onMaternal),
          ],
          UserRole.chw => [
            ActionTile(title: 'General triage', subtitle: 'লক্ষণ সংগ্রহ করুন',
              icon: Icons.monitor_heart_outlined, onTap: onGeneral),
            ActionTile(title: 'Maternal risk', subtitle: 'গর্ভাবস্থা পরীক্ষা',
              icon: Icons.favorite_outline, tint: const Color(0xFFCB4E79),
              onTap: onMaternal),
            ActionTile(title: 'Patient list', subtitle: 'রোগী খুঁজুন',
              icon: Icons.people_outline, tint: const Color(0xFF15803D),
              onTap: onPatients),
            ActionTile(title: 'Alerts', subtitle: 'Referral follow-up',
              icon: Icons.notifications_none, tint: const Color(0xFFA77907),
              onTap: onAlerts),
          ],
          UserRole.doctor => [
            ActionTile(title: 'Referrals', subtitle: 'Case review',
              icon: Icons.assignment_outlined, onTap: onCases),
            ActionTile(title: 'Alerts', subtitle: 'Emergency alerts',
              icon: Icons.notifications_active_outlined,
              tint: const Color(0xFFB42334), onTap: onAlerts),
          ],
          UserRole.admin => [
            ActionTile(title: 'Reports', subtitle: 'System statistics',
              icon: Icons.bar_chart, onTap: onReports),
            ActionTile(title: 'Users', subtitle: 'Role oversight',
              icon: Icons.manage_accounts_outlined,
              onTap: () => showDemoNotice(context, 'Tap the Users navigation tab below.')),
          ],
        },
      ),
      _gap,
      const InfoNotice('All statistics and records on this preview are examples. '
        'The medical backend and clinical risk engine are not connected.'),
    ]);
  }
}

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key, required this.patients,
    required this.onAdd, required this.onGeneral, required this.onMaternal});
  final List<PatientRecord> patients;
  final VoidCallback onAdd;
  final ValueChanged<PatientRecord> onGeneral, onMaternal;
  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}
class _PatientListScreenState extends State<PatientListScreen> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final results = widget.patients.where((p) =>
      p.name.toLowerCase().contains(_query.trim().toLowerCase())).toList();
    return ListView(padding: const EdgeInsets.all(18), children: [
      const SectionTitle('Patient list'),
      TextField(decoration: const InputDecoration(
        labelText: 'Search patient by name', prefixIcon: Icon(Icons.search)),
        onChanged: (v) => setState(() => _query = v)),
      _gap,
      for (final p in results)
        Card(child: Padding(padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(p.name.substring(0, 1))),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${p.age} years • ${p.village} • '
                '${p.pregnant ? 'Maternal' : 'General'}')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: () => widget.onGeneral(p),
                child: const Text('General triage')),
              if (p.pregnant)
                OutlinedButton(onPressed: () => widget.onMaternal(p),
                  child: const Text('Maternal risk')),
            ]),
          ]))),
      if (results.isEmpty) const Center(child: Padding(
        padding: EdgeInsets.all(30), child: Text('No matching patient found.'))),
      _gap,
      FilledButton.icon(onPressed: widget.onAdd,
        icon: const Icon(Icons.person_add_alt_1), label: const Text('Add patient')),
    ]);
  }
}

class AddPatientScreen extends StatefulWidget {
  const AddPatientScreen({super.key, required this.onSave});
  final ValueChanged<PatientRecord> onSave;
  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}
class _AddPatientScreenState extends State<AddPatientScreen> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _village = TextEditingController();
  final _phone = TextEditingController();
  final _union = TextEditingController();
  final _upazila = TextEditingController();
  final _district = TextEditingController();
  final _emergencyContact = TextEditingController();
  String _gender = 'Female';
  bool _pregnant = false;
  @override
  void dispose() {
    for (final c in [_name, _age, _village, _phone, _union, _upazila,
      _district, _emergencyContact]) { c.dispose(); }
    super.dispose();
  }
  String? _required(String? s) => (s == null || s.trim().isEmpty) ? 'Required' : null;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Register patient')),
    body: Form(key: _key, child: ListView(padding: const EdgeInsets.all(18), children: [
      const InfoNotice('Demo patient details stay in memory only and are not '
        'saved to PostgreSQL.'),
      _gap,
      TextFormField(controller: _name, validator: _required,
        decoration: const InputDecoration(labelText: 'Patient full name *')),
      _gap,
      TextFormField(controller: _age, keyboardType: TextInputType.number,
        validator: (v) {
          final value = int.tryParse(v ?? '');
          return value == null || value < 0 || value > 120 ? 'Enter a valid age' : null;
        }, decoration: const InputDecoration(labelText: 'Age *')),
      _gap,
      DropdownButtonFormField<String>(initialValue: _gender,
        decoration: const InputDecoration(labelText: 'Gender'),
        items: const ['Female', 'Male', 'Other']
          .map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
        onChanged: (v) => setState(() => _gender = v ?? 'Female')),
      _gap,
      TextFormField(controller: _village, validator: _required,
        decoration: const InputDecoration(labelText: 'Village *')),
      _gap,
      TextFormField(controller: _union,
        decoration: const InputDecoration(labelText: 'Union (optional)')),
      _gap,
      TextFormField(controller: _upazila,
        decoration: const InputDecoration(labelText: 'Upazila (optional)')),
      _gap,
      TextFormField(controller: _district,
        decoration: const InputDecoration(labelText: 'District (optional)')),
      _gap,
      TextFormField(controller: _phone, keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'Phone (optional)')),
      _gap,
      TextFormField(controller: _emergencyContact, keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'Emergency contact (optional)')),
      _gap,
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Pregnant patient'),
        subtitle: const Text('Enables maternal risk assessment'),
        value: _pregnant, onChanged: (v) => setState(() => _pregnant = v)),
      _gap,
      FilledButton(onPressed: () {
        if (!_key.currentState!.validate()) return;
        widget.onSave(PatientRecord(name: _name.text.trim(),
          age: int.parse(_age.text), gender: _gender, village: _village.text.trim(),
          pregnant: _pregnant, phone: _phone.text.trim(),
          union: _union.text.trim(), upazila: _upazila.text.trim(),
          district: _district.text.trim(),
          emergencyContact: _emergencyContact.text.trim()));
      }, child: const Text('Save patient (demo)')),
    ])),
  );
}

class GeneralTriageScreen extends StatefulWidget {
  const GeneralTriageScreen({super.key, this.patient});
  final PatientRecord? patient;
  @override
  State<GeneralTriageScreen> createState() => _GeneralTriageScreenState();
}
class _GeneralTriageScreenState extends State<GeneralTriageScreen> {
  final _key = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _days = TextEditingController();
  final _temperature = TextEditingController();
  final _comorbidity = TextEditingController();
  final Map<String, bool> _symptoms = {
    'Fever': false, 'Cough': false, 'Breathing difficulty': false,
    'Chest pain': false, 'Diarrhea': false, 'Vomiting': false,
    'Headache': false, 'Weakness': false,
  };
  @override
  void dispose() {
    _description.dispose(); _days.dispose(); _temperature.dispose();
    _comorbidity.dispose(); super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final danger = _symptoms['Breathing difficulty']! || _symptoms['Chest pain']!;
    return Scaffold(
      appBar: AppBar(title: const Text('General symptom triage')),
      body: Form(key: _key, child: ListView(padding: const EdgeInsets.all(18), children: [
        const Text('Step 1 / 2 • Symptom data', style: TextStyle(
          fontWeight: FontWeight.w800, color: AppPalette.primary)),
        _gap,
        if (widget.patient != null) Card(child: ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(widget.patient!.name),
          subtitle: Text('${widget.patient!.age} years • ${widget.patient!.village}'))),
        const InfoNotice('This is an input-design preview. Do not enter actual patient '
          'information. No clinical score is calculated.'),
        const FormSection('Describe the problem'),
        TextFormField(controller: _description, maxLines: 3,
          validator: (v) => v == null || v.trim().isEmpty
            ? 'Describe the symptoms' : null,
          decoration: const InputDecoration(labelText: 'Symptoms *',
            hintText: 'e.g. fever, cough and weakness')),
        _gap,
        TextFormField(controller: _days, keyboardType: TextInputType.number,
          validator: (v) {
            final number = int.tryParse(v ?? '');
            return number == null || number < 0 ? 'Enter valid days' : null;
          },
          decoration: const InputDecoration(labelText: 'Duration (days) *')),
        _gap,
        TextFormField(controller: _temperature,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Temperature (°F), optional')),
        const FormSection('Symptoms and danger signs'),
        for (final entry in _symptoms.entries)
          Card(margin: const EdgeInsets.only(bottom: 7), child: CheckboxListTile(
            title: Text(entry.key), value: entry.value,
            controlAffinity: ListTileControlAffinity.trailing,
            onChanged: (v) => setState(() => _symptoms[entry.key] = v ?? false))),
        if (danger) ...[
          const InfoNotice('Chest pain or breathing difficulty can be a serious '
            'warning sign. Seek urgent medical assessment; do not wait for this '
            'demo form or a calculated score.', emergency: true),
          _gap,
        ],
        TextFormField(controller: _comorbidity,
          decoration: const InputDecoration(labelText: 'Comorbidity (optional)',
            hintText: 'Diabetes, asthma, heart disease...')),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () {
            if (!_key.currentState!.validate()) return;
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const FollowUpScreen()));
          },
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Continue to follow-up (demo)'),
        ),
      ])),
    );
  }
}

class FollowUpScreen extends StatefulWidget {
  const FollowUpScreen({super.key});
  @override
  State<FollowUpScreen> createState() => _FollowUpScreenState();
}
class _FollowUpScreenState extends State<FollowUpScreen> {
  final Map<String, String> _answers = {};
  static const _questions = [
    'Is the breathing difficulty severe?',
    'Does the patient feel extremely weak?',
    'Can the patient keep food and water down?',
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Follow-up questions')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Step 2 / 2 • Sample follow-up',
        style: TextStyle(color: AppPalette.primary, fontWeight: FontWeight.w800)),
      _gap,
      const InfoNotice('Example follow-up UI only. Actual question selection '
        'must be supplied by the Django backend after the agent is implemented.'),
      for (final question in _questions) ...[
        FormSection(question),
        Card(child: Padding(padding: const EdgeInsets.all(10),
          child: Wrap(spacing: 8, children: [
            for (final choice in const ['Yes', 'No', 'Unsure'])
              ChoiceChip(label: Text(choice),
                selected: _answers[question] == choice,
                onSelected: (_) => setState(() => _answers[question] = choice)),
          ]))),
      ],
      _gap,
      FilledButton(onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RiskResultScreen(
          category: 'General symptom triage',
          level: RiskLevel.moderate, score: '30',
          reasons: ['Example: fever and cough', 'Example: symptoms for 3 days'],
          recommendation: 'Community Health Worker follow-up recommended '
            '(document sample only).',
        ))),
        child: const Text('View sample result')),
    ]),
  );
}

class MaternalRiskScreen extends StatefulWidget {
  const MaternalRiskScreen({super.key, this.patient});
  final PatientRecord? patient;
  @override
  State<MaternalRiskScreen> createState() => _MaternalRiskScreenState();
}
class _MaternalRiskScreenState extends State<MaternalRiskScreen> {
  final _key = GlobalKey<FormState>();
  final _week = TextEditingController();
  final _systolic = TextEditingController();
  final _diastolic = TextEditingController();
  final _hemoglobin = TextEditingController();
  final _anc = TextEditingController();
  final _bloodSugar = TextEditingController();
  final _bodyTemperature = TextEditingController();
  final _heartRate = TextEditingController();
  final Map<String, bool> _dangerSigns = {
    'Bleeding': false,
    'Swelling': false,
    'Severe headache': false,
    'Reduced fetal movement': false,
    'Previous miscarriage': false,
    'Previous C-section': false,
    'Previous complications': false,
  };
  @override
  void dispose() {
    for (final c in [_week, _systolic, _diastolic, _hemoglobin, _anc,
      _bloodSugar, _bodyTemperature, _heartRate]) {
      c.dispose();
    }
    super.dispose();
  }
  Widget _numeric(TextEditingController ctl, String label,
      {bool integer = true, bool optional = false}) => TextFormField(
    controller: ctl,
    keyboardType: TextInputType.numberWithOptions(decimal: !integer),
    decoration: InputDecoration(labelText: label),
    validator: (v) {
      if (optional && (v == null || v.trim().isEmpty)) return null;
      final n = double.tryParse(v ?? '');
      return n == null || !n.isFinite || n < 0 || (integer && n != n.roundToDouble())
        ? 'Enter a valid number' : null;
    },
  );
  @override
  Widget build(BuildContext context) {
    final emergencySign = _dangerSigns['Bleeding']! || _dangerSigns['Severe headache']!;
    return Scaffold(
      appBar: AppBar(title: const Text('Maternal risk monitoring')),
      body: Form(key: _key, child: ListView(padding: const EdgeInsets.all(18), children: [
        const InfoNotice('Pregnancy monitoring input preview only. '
          'No actual maternal risk is computed or sent to a backend.'),
        _gap,
        const InfoNotice('Heavy bleeding, seizures, loss of consciousness, '
          'or other emergency symptoms require immediate medical care. '
          'Do not wait to finish this form.', emergency: true),
        if (widget.patient != null) ...[
          _gap, Card(child: ListTile(leading: const Icon(Icons.person),
            title: Text(widget.patient!.name),
            subtitle: const Text('Selected maternal patient'))),
        ],
        const FormSection('Pregnancy details'),
        _numeric(_week, 'Pregnancy week *'),
        _gap,
        _numeric(_anc, 'ANC visit count *'),
        const FormSection('Vital signs'),
        _numeric(_systolic, 'Systolic BP (mmHg) *'),
        _gap,
        _numeric(_diastolic, 'Diastolic BP (mmHg) *'),
        _gap,
        _numeric(_hemoglobin, 'Hemoglobin (g/dL) *', integer: false),
        _gap,
        _numeric(_bloodSugar, 'Blood sugar (optional)',
          integer: false, optional: true),
        _gap,
        _numeric(_bodyTemperature, 'Body temperature °F (optional)',
          integer: false, optional: true),
        _gap,
        _numeric(_heartRate, 'Heart rate (optional)', optional: true),
        const FormSection('Danger signs / previous history'),
        for (final entry in _dangerSigns.entries)
          Card(margin: const EdgeInsets.only(bottom: 7),
            child: SwitchListTile(title: Text(entry.key),
              value: entry.value,
              onChanged: (v) => setState(() => _dangerSigns[entry.key] = v))),
        if (emergencySign) ...[
          _gap,
          const InfoNotice('A danger sign has been selected. Seek prompt '
            'medical assessment now. This demo does not replace emergency '
            'referral.', emergency: true),
        ],
        _gap,
        FilledButton(onPressed: () {
          if (!_key.currentState!.validate()) return;
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
            const RiskResultScreen(
              category: 'Maternal risk monitoring',
              level: RiskLevel.emergency, score: null,
              reasons: ['Example only: BP 165/112',
                'Example only: bleeding during pregnancy'],
              recommendation: 'Immediate hospital referral recommended '
                '(document example, unrelated to your entries).',
            )));
        }, child: const Text('View example maternal result')),
      ])),
    );
  }
}

class RiskResultScreen extends StatelessWidget {
  const RiskResultScreen({super.key, required this.category,
    required this.level, required this.reasons, required this.recommendation,
    this.score});
  final String category;
  final RiskLevel level;
  final String? score;
  final List<String> reasons;
  final String recommendation;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Risk result — SAMPLE')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const InfoNotice('This is a fixed example from the project documentation. '
        'It is NOT calculated from form answers and is NOT a diagnosis.'),
      _gap,
      Card(child: Padding(padding: const EdgeInsets.all(24),
        child: Column(children: [
          CircleAvatar(radius: 51, backgroundColor: level.background,
            child: Text(score ?? '!', style: TextStyle(fontSize: 34,
              fontWeight: FontWeight.w900, color: level.foreground))),
          _gap,
          RiskBadge(level),
          const SizedBox(height: 10),
          Text(category, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19,
              fontWeight: FontWeight.w800, color: AppPalette.navy)),
          const SizedBox(height: 5),
          const Text('Document example • Preview only',
            style: TextStyle(color: AppPalette.muted)),
        ]))),
      const SectionTitle('Example reasons'),
      Card(child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final item in reasons) Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.circle, size: 8, color: AppPalette.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(item)),
            ]))]))),
      const SectionTitle('Example recommendation'),
      InfoNotice(recommendation, emergency: level == RiskLevel.emergency),
      _gap,
      const InfoNotice('If there are real serious symptoms such as chest pain, '
        'difficulty breathing, pregnancy bleeding or seizures, seek emergency '
        'medical attention without relying on this preview.', emergency: true),
      _gap,
      FilledButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        child: const Text('Back to dashboard')),
    ]),
  );
}

class PatientHistoryScreen extends StatelessWidget {
  const PatientHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18), children: [
      const SectionTitle('Health history'),
      const InfoNotice('These are fictional timeline entries, not retrieved '
        'from Django or the patient-history API.'),
      _gap,
      const Card(child: ListTile(
        leading: Icon(Icons.favorite_outline, color: AppPalette.primary),
        title: Text('Maternal risk • Example'),
        subtitle: Text('12 Sep 2026 • Referral pending'),
        trailing: RiskBadge(RiskLevel.high))),
      const Card(child: ListTile(
        leading: Icon(Icons.monitor_heart_outlined, color: AppPalette.primary),
        title: Text('General triage • Example'),
        subtitle: Text('10 Sep 2026 • Follow-up'),
        trailing: RiskBadge(RiskLevel.moderate))),
      const Card(child: ListTile(
        leading: Icon(Icons.edit_note_outlined, color: AppPalette.primary),
        title: Text('Doctor note • Example'),
        subtitle: Text('8 Sep 2026 • Follow-up advised'))),
    ],
  );
}

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key, required this.cases});
  final List<ReferralRecord> cases;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18), children: [
      const SectionTitle('Referral & alerts'),
      const InfoNotice('Example alerts, not live messages. Actual alert '
        'visibility must be enforced using backend permissions.'),
      _gap,
      for (final item in cases) Card(child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.notification_important_outlined,
              color: AppPalette.primary),
            const SizedBox(width: 6),
            Expanded(child: Text(item.patient,
              style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 8),
          Text(item.type, style: const TextStyle(color: AppPalette.muted)),
          const SizedBox(height: 8),
          Text(item.description),
          const SizedBox(height: 10),
          RiskBadge(item.level),
        ]))),
    ],
  );
}

class DoctorCasesScreen extends StatelessWidget {
  const DoctorCasesScreen({super.key, required this.cases});
  final List<ReferralRecord> cases;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18), children: [
      const SectionTitle('Referred cases'),
      const InfoNotice('Only sample cases are visible. A production Doctor '
        'must be authenticated and authorized by Django to review a case.'),
      _gap,
      for (final item in cases)
        Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text(item.patient,
            style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Padding(padding: const EdgeInsets.only(top: 7),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(item.description), const SizedBox(height: 7),
                RiskBadge(item.level)])),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => DoctorReviewScreen(referral: item))),
        )),
    ],
  );
}

class DoctorReviewScreen extends StatefulWidget {
  const DoctorReviewScreen({super.key, required this.referral});
  final ReferralRecord referral;
  @override
  State<DoctorReviewScreen> createState() => _DoctorReviewScreenState();
}
class _DoctorReviewScreenState extends State<DoctorReviewScreen> {
  final _note = TextEditingController();
  String _status = 'Pending';
  @override
  void dispose() { _note.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Doctor review')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const InfoNotice('Doctor note preview only. Do not enter actual '
        'patient information; this note is not saved to any database.'),
      _gap,
      Card(child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.referral.patient,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          _smallGap,
          Text(widget.referral.description),
          _smallGap,
          RiskBadge(widget.referral.level),
        ]))),
      const FormSection('Doctor note'),
      TextField(controller: _note, maxLines: 5,
        decoration: const InputDecoration(labelText: 'Clinical note (demo only)')),
      const FormSection('Case status'),
      DropdownButtonFormField<String>(initialValue: _status,
        decoration: const InputDecoration(labelText: 'Review status'),
        items: const ['Pending', 'Reviewed', 'Completed']
          .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => _status = v ?? 'Pending')),
      _gap,
      FilledButton.icon(
        icon: const Icon(Icons.check_circle_outline),
        onPressed: () => showDemoNotice(context,
          'Preview only: status is $_status. Nothing was saved.'),
        label: const Text('Save preview review')),
    ]),
  );
}

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18), children: [
      const SectionTitle('User management'),
      const InfoNotice('Example role list. Real user and permission changes '
        'must occur only on authenticated admin endpoints.'),
      _gap,
      const Card(child: ListTile(leading: CircleAvatar(child: Icon(Icons.person)),
        title: Text('Dr A (sample)'), subtitle: Text('Doctor • Active'))),
      const Card(child: ListTile(leading: CircleAvatar(child: Icon(Icons.person)),
        title: Text('CHW B (sample)'),
        subtitle: Text('Community Health Worker • Active'))),
      const Card(child: ListTile(leading: CircleAvatar(child: Icon(Icons.person)),
        title: Text('Patient C (sample)'), subtitle: Text('Patient • Active'))),
    ],
  );
}

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18), children: [
      const SectionTitle('Reports and statistics'),
      const InfoNotice('All metrics are UI placeholders; '
        'they do not reflect current clinical operations.'),
      _gap,
      const Row(children: [MetricTile('300', 'Patients'), SizedBox(width: 8),
        MetricTile('180', 'General'), SizedBox(width: 8),
        MetricTile('120', 'Maternal')]),
      _gap,
      const Row(children: [MetricTile('35', 'High Risk'), SizedBox(width: 8),
        MetricTile('09', 'Emergency'), SizedBox(width: 8),
        MetricTile('14', 'Pending')]),
      const SectionTitle('Case distribution (example)'),
      const Card(child: Padding(padding: EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('General triage — 60%'),
          SizedBox(height: 7),
          LinearProgressIndicator(value: .6, minHeight: 10),
          SizedBox(height: 20),
          Text('Maternal risk — 40%'),
          SizedBox(height: 7),
          LinearProgressIndicator(value: .4, minHeight: 10),
        ]))),
    ],
  );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.role, required this.onLogout});
  final UserRole role;
  final VoidCallback onLogout;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18), children: [
      const SectionTitle('Account & preferences'),
      Card(child: ListTile(leading: const Icon(Icons.account_circle_outlined),
        title: Text(role.title), subtitle: const Text('Demo preview account'))),
      const Card(child: ListTile(leading: Icon(Icons.language),
        title: Text('Language / ভাষা'),
        subtitle: Text('Bangla-first + English helpers'))),
      const Card(child: ListTile(leading: Icon(Icons.security_outlined),
        title: Text('Data privacy'),
        subtitle: Text('No real data is persisted in this preview'))),
      _gap,
      OutlinedButton.icon(onPressed: onLogout,
        icon: const Icon(Icons.logout), label: const Text('Sign out')),
    ],
  );
}