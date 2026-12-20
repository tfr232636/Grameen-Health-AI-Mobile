import 'package:flutter/material.dart';

import 'features/admin/admin_live_dashboard.dart';
import 'features/patient/patient_live_dashboard.dart';
import 'features/chw/chw_live_screen.dart';
import 'features/doctor/doctor_live_screen.dart';
import 'features/patient/patient_live_history_screen.dart';
import 'features/admin/admin_live_reports_screen.dart';
import 'features/admin/admin_live_users_screen.dart';

import 'features/auth/auth_service.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/verify_otp_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'design.dart';
import 'screens.dart';
import 'l10n/app_localizations.dart';
import 'core/language_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GrameenHealthAIApp());
}

class GrameenHealthAIApp extends StatefulWidget {
  const GrameenHealthAIApp({super.key});

  @override
  State<GrameenHealthAIApp> createState() => _GrameenHealthAIAppState();
}

enum _PasswordResetStep { none, email, otp, password }

class _GrameenHealthAIAppState extends State<GrameenHealthAIApp> {
  final AuthService _auth = AuthService();
  final LanguageService _languageService = LanguageService();
  Locale _locale = const Locale('en');
  bool _loading = true;
  bool _showRegister = false;

  _PasswordResetStep _resetStep = _PasswordResetStep.none;

  String _resetEmail = '';
  String _resetToken = '';

  bool _resetSucceeded = false;
  AuthUser? _user;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _restoreSession();
  }

  Future<void> _loadLanguage() async {
    try {
      final savedLocale = await _languageService.loadLanguage();

      if (!mounted) return;

      setState(() {
        _locale = savedLocale;
      });
    } catch (_) {
      // Keep English as the default language.
    }
  }

  Future<void> _changeLanguage(Locale locale) async {
    if (!mounted || _locale == locale) return;

    if (locale.languageCode != 'en' && locale.languageCode != 'bn') {
      return;
    }

    setState(() {
      _locale = locale;
    });

    try {
      await _languageService.saveLanguage(locale);
    } catch (error) {
      debugPrint('Language preference save failed: $error');
    }
  }

  Future<void> _restoreSession() async {
    try {
      final user = await _auth.restoreSession();
      if (mounted) setState(() => _user = user);
    } catch (_) {
      // Connection may be offline; show Login while retaining saved tokens.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openPasswordReset(String email) {
    setState(() {
      _notice = null;
      _showRegister = false;
      _resetSucceeded = false;
      _resetEmail = email;
      _resetToken = '';
      _resetStep = _PasswordResetStep.email;
    });
  }

  void _restartPasswordReset() {
    setState(() {
      _resetToken = '';
      _resetStep = _PasswordResetStep.email;
    });
  }

  void _closePasswordReset({bool success = false}) {
    setState(() {
      _resetStep = _PasswordResetStep.none;
      _resetEmail = '';
      _resetToken = '';
      _showRegister = false;
      _notice = null;
      _resetSucceeded = success;
    });
  }

  Widget _buildPasswordReset() {
    final screen = switch (_resetStep) {
      _PasswordResetStep.email => ForgotPasswordScreen(
        authService: _auth,
        initialEmail: _resetEmail,
        onLanguageChanged: _changeLanguage,
        onBack: () => _closePasswordReset(),
        onCodeRequested: (email) {
          setState(() {
            _resetEmail = email;
            _resetToken = '';
            _resetStep = _PasswordResetStep.otp;
          });
        },
      ),

      _PasswordResetStep.otp => VerifyOtpScreen(
        authService: _auth,
        email: _resetEmail,
        onLanguageChanged: _changeLanguage,
        onBack: _restartPasswordReset,
        onVerified: (token) {
          setState(() {
            _resetToken = token;
            _resetStep = _PasswordResetStep.password;
          });
        },
      ),

      _PasswordResetStep.password => ResetPasswordScreen(
        authService: _auth,
        email: _resetEmail,
        resetToken: _resetToken,
        onLanguageChanged: _changeLanguage,
        onBack: _restartPasswordReset,
        onResetSuccess: () {
          _closePasswordReset(success: true);
        },
      ),

      _PasswordResetStep.none => const SizedBox.shrink(),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (_resetStep == _PasswordResetStep.email) {
          _closePasswordReset();
        } else {
          _restartPasswordReset();
        }
      },
      child: screen,
    );
  }

  Future<void> _logout() async {
    try {
      await _auth.logout();
    } finally {
      if (mounted) {
        setState(() {
          _user = null;
          _showRegister = false;
          _notice = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Grameen Health AI',
    debugShowCheckedModeBanner: false,
    theme: grameenTheme(),
    locale: _locale,
    // Bangla and English localization support
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: _loading
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : _user != null
        ? AppShell(
            key: ValueKey(_user!.id),
            role: _user!.role,
            onLogout: () {
              _logout();
            },
            locale: _locale,
            onLanguageChanged: _changeLanguage,
          )
        : _resetStep != _PasswordResetStep.none
        ? _buildPasswordReset()
        : _showRegister
        ? RegisterScreen(
            authService: _auth,
            onLanguageChanged: _changeLanguage,
            onBack: () => setState(() => _showRegister = false),
            onRegistered: (message) => setState(() {
              _notice = message;
              _showRegister = false;
            }),
          )
        : LoginScreen(
            authService: _auth,
            notice: _notice,
            onLanguageChanged: _changeLanguage,
            onLogin: (user) => setState(() {
              _user = user;
              _resetSucceeded = false;
              _notice = null;
            }),
            onForgotPassword: _openPasswordReset,
            resetSucceeded: _resetSucceeded,
            onRegister: () => setState(() {
              _resetSucceeded = false;
              _notice = null;
              _showRegister = true;
            }),
          ),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.role,
    required this.onLogout,
    required this.locale,
    required this.onLanguageChanged,
  });

  final UserRole role;
  final VoidCallback onLogout;
  final Locale locale;
  final ValueChanged<Locale> onLanguageChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = switch (widget.role) {
      UserRole.patient => const [
        (Icons.home_outlined, 'Home'),
        (Icons.history, 'History'),
        (Icons.person_outline, 'Profile'),
      ],
      UserRole.chw => const [
        (Icons.home_outlined, 'Home'),
        (Icons.people_outline, 'Patients'),
        (Icons.notifications_none, 'Alerts'),
        (Icons.person_outline, 'Profile'),
      ],
      UserRole.doctor => const [
        (Icons.home_outlined, 'Home'),
        (Icons.assignment_outlined, 'Cases'),
        (Icons.notifications_none, 'Alerts'),
        (Icons.person_outline, 'Profile'),
      ],
      UserRole.admin => const [
        (Icons.home_outlined, 'Home'),
        (Icons.manage_accounts_outlined, 'Users'),
        (Icons.bar_chart, 'Reports'),
        (Icons.person_outline, 'Profile'),
      ],
    };
    late final List<Widget> screens;
    switch (widget.role) {
      case UserRole.patient:
        screens = [
          const PatientLiveDashboard(),
          const PatientLiveHistoryScreen(),
          ProfileScreen(role: widget.role, onLogout: widget.onLogout),
        ];
      case UserRole.chw:
        screens = [
          ChwLiveScreen(
            page: ChwPage.home,
            onPatients: () => setState(() => _tab = 1),
            onAlerts: () => setState(() => _tab = 2),
          ),
          const ChwLiveScreen(page: ChwPage.patients),
          const ChwLiveScreen(page: ChwPage.alerts),
          ProfileScreen(role: widget.role, onLogout: widget.onLogout),
        ];
      case UserRole.doctor:
        screens = [
          DoctorLiveScreen(
            page: DoctorPage.home,
            onCases: () => setState(() => _tab = 1),
            onAlerts: () => setState(() => _tab = 2),
          ),
          const DoctorLiveScreen(page: DoctorPage.cases),
          const DoctorLiveScreen(page: DoctorPage.alerts),
          ProfileScreen(role: widget.role, onLogout: widget.onLogout),
        ];
      case UserRole.admin:
        screens = [
          const AdminLiveDashboard(),
          const AdminLiveUsersScreen(),
          const AdminLiveReportsScreen(),
          ProfileScreen(role: widget.role, onLogout: widget.onLogout),
        ];
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.appTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Language / ভাষা',
            icon: const Icon(Icons.language),
            onSelected: (value) {
              widget.onLanguageChanged(Locale(value));
            },
            itemBuilder: (context) => [
              CheckedPopupMenuItem<String>(
                value: 'en',
                checked: widget.locale.languageCode == 'en',
                child: const Text('English'),
              ),
              CheckedPopupMenuItem<String>(
                value: 'bn',
                checked: widget.locale.languageCode == 'bn',
                child: const Text('বাংলা'),
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                'UI PREVIEW',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: widget.role == UserRole.chw || widget.role == UserRole.doctor
          ? KeyedSubtree(key: ValueKey(_tab), child: screens[_tab])
          : IndexedStack(index: _tab, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final tab in tabs)
            NavigationDestination(icon: Icon(tab.$1), label: tab.$2),
        ],
      ),
    );
  }
}
